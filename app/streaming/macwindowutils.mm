#include "macwindowutils.h"

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QTimer>

#import <AppKit/AppKit.h>

#define FULLSCREEN_EXIT_TIMEOUT_MS 3000
#define FULLSCREEN_RESTORE_POLL_MS 250

static NSWindow* getNativeWindow(QWindow* window)
{
    return ((NSView*)window->winId()).window;
}

static void restoreFullScreenWhenReady(QWindow* window)
{
    // Entering full-screen fails while macOS is still switching away from the
    // streaming window's space, so wait until our window has settled on screen.
    // This also avoids switching spaces if the user is busy in another app.
    QTimer* timer = new QTimer(window);
    timer->setInterval(FULLSCREEN_RESTORE_POLL_MS);
    QObject::connect(timer, &QTimer::timeout, window, [window, timer, readyCount = 0]() mutable {
        bool ready = window->isVisible() && NSApp.active && getNativeWindow(window).onActiveSpace;
        readyCount = ready ? readyCount + 1 : 0;
        if (readyCount >= 2) {
            timer->stop();
            timer->deleteLater();
            window->setWindowStates(window->windowStates() | Qt::WindowFullScreen);
        }
    });
    timer->start();
}

void MacWindowUtils::leaveFullScreenUntilNextShow(QWindow* window)
{
    __block bool exited = false;
    id observer = [[NSNotificationCenter defaultCenter] addObserverForName:NSWindowDidExitFullScreenNotification
                                                                   object:getNativeWindow(window)
                                                                    queue:nil
                                                               usingBlock:^(NSNotification*) {
                                                                   exited = true;
                                                               }];

    window->setWindowStates(window->windowStates() & ~Qt::WindowFullScreen);

    QElapsedTimer timer;
    timer.start();
    while (!exited && !timer.hasExpired(FULLSCREEN_EXIT_TIMEOUT_MS)) {
        QCoreApplication::processEvents(QEventLoop::ExcludeUserInputEvents, 20);
        [NSThread sleepForTimeInterval:0.005];
    }

    [[NSNotificationCenter defaultCenter] removeObserver:observer];

    if (!exited) {
        qWarning("Timed out waiting for the window to leave full-screen");
    }

    QObject* context = new QObject(window);
    QObject::connect(window, &QWindow::visibleChanged, context, [window, context](bool visible) {
        if (visible) {
            context->deleteLater();
            restoreFullScreenWhenReady(window);
        }
    });
}
