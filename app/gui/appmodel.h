#pragma once

#include "backend/boxartmanager.h"
#include "backend/computermanager.h"
#include "backend/playhistory.h"
#include "streaming/session.h"

#include <QAbstractListModel>
#include <QColor>
#include <QVector>

class AppModel : public QAbstractListModel
{
    Q_OBJECT

    enum Roles
    {
        NameRole = Qt::UserRole,
        RunningRole,
        BoxArtRole,
        HiddenRole,
        AppIdRole,
        DirectLaunchRole,
        AppCollectorGameRole,
        LastPlayedRole,
        PlayTimeRole,
    };

    // The app to highlight above the grid: the running app if there is one,
    // otherwise the most recently played app. The ID is 0 if there's neither.
    Q_PROPERTY(int featuredAppId READ featuredAppId NOTIFY featuredAppChanged)
    Q_PROPERTY(QString featuredAppName READ featuredAppName NOTIFY featuredAppChanged)
    Q_PROPERTY(bool featuredAppRunning READ featuredAppRunning NOTIFY featuredAppChanged)
    Q_PROPERTY(bool featuredAppCollectorGame READ featuredAppCollectorGame NOTIFY featuredAppChanged)
    Q_PROPERTY(QUrl featuredAppBoxArt READ featuredAppBoxArt NOTIFY featuredAppChanged)
    Q_PROPERTY(qint64 featuredAppLastPlayed READ featuredAppLastPlayed NOTIFY featuredAppChanged)
    Q_PROPERTY(qint64 featuredAppPlayTime READ featuredAppPlayTime NOTIFY featuredAppChanged)

public:
    explicit AppModel(QObject *parent = nullptr);

    // Must be called before any QAbstractListModel functions
    Q_INVOKABLE void initialize(ComputerManager* computerManager, QString computerUuid, bool showHiddenGames);

    Q_INVOKABLE Session* createSessionForApp(int appId);

    Q_INVOKABLE int getDirectLaunchAppIndex();

    Q_INVOKABLE int getRunningAppId();

    Q_INVOKABLE QString getRunningAppName();

    Q_INVOKABLE void quitRunningApp();

    Q_INVOKABLE void setAppHidden(int appIndex, bool hidden);

    Q_INVOKABLE void setAppDirectLaunch(int appIndex, bool directLaunch);

    // Picks up sessions that were streamed since the history was last loaded
    Q_INVOKABLE void reloadPlayHistory();

    Q_INVOKABLE QUrl getBoxArt(int appId);

    // Returns a dark color matching the box art, suitable as background for light text
    Q_INVOKABLE QColor getBoxArtTint(const QUrl& boxArt);

    int featuredAppId() const { return featuredApp().id; }
    QString featuredAppName() const { return featuredApp().name; }
    bool featuredAppRunning() const { return m_CurrentGameId != 0 && featuredApp().id == m_CurrentGameId; }
    bool featuredAppCollectorGame() const { return featuredApp().isAppCollectorGame; }
    QUrl featuredAppBoxArt() { return getBoxArt(featuredApp().id); }
    qint64 featuredAppLastPlayed() const { return historyForApp(featuredApp()).lastPlayedMs; }
    qint64 featuredAppPlayTime() const { return historyForApp(featuredApp()).playTimeSecs; }

    QVariant data(const QModelIndex &index, int role) const override;

    int rowCount(const QModelIndex &parent) const override;

    virtual QHash<int, QByteArray> roleNames() const override;

private slots:
    void handleComputerStateChanged(QSharedPointer<NvComputer> computer);

    void handleBoxArtLoaded(QSharedPointer<NvComputer> computer, NvApp app, QUrl image);

    void handleSortModeChanged();

signals:
    void computerLost();
    void featuredAppChanged();

private:
    void updateAppList(QVector<NvApp> newList);

    QVector<NvApp> getVisibleApps(const QVector<NvApp>& appList);

    bool isAppCurrentlyVisible(const NvApp& app);

    void sortApps(QVector<NvApp>& appList) const;

    PlayHistory::Entry historyForApp(const NvApp& app) const;

    NvApp featuredApp() const;

    QSharedPointer<NvComputer> m_Computer;
    BoxArtManager m_BoxArtManager;
    ComputerManager* m_ComputerManager;
    QVector<NvApp> m_VisibleApps, m_AllApps;
    QHash<QString, PlayHistory::Entry> m_PlayHistory;
    QHash<QUrl, QColor> m_BoxArtTints;
    int m_CurrentGameId;
    bool m_ShowHiddenGames;
};
