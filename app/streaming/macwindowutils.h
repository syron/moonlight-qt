#pragma once

#include <QWindow>

namespace MacWindowUtils
{
    // Takes the window out of its full-screen space and waits for that to finish.
    // The window will return to full-screen once it has been hidden and shown again.
    //
    // Hiding a window that is still in a full-screen space strands it there. macOS
    // won't switch back to that space when the window is shown again, and it also
    // prevents our streaming window from entering full-screen.
    void leaveFullScreenUntilNextShow(QWindow* window);
}
