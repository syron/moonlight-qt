#include "appmodel.h"

#include "settings/streamingpreferences.h"

#include <QImageReader>

#include <algorithm>
#include <utility>

AppModel::AppModel(QObject *parent)
    : QAbstractListModel(parent)
{
    connect(&m_BoxArtManager, &BoxArtManager::boxArtLoadComplete,
            this, &AppModel::handleBoxArtLoaded);
    connect(StreamingPreferences::get(), &StreamingPreferences::appSortModeChanged,
            this, &AppModel::handleSortModeChanged);
}

void AppModel::initialize(ComputerManager* computerManager, QString computerUuid, bool showHiddenGames)
{
    m_ComputerManager = computerManager;
    m_Computer.clear();
    m_CurrentGameId = 0;
    m_ShowHiddenGames = showHiddenGames;
    connect(m_ComputerManager, &ComputerManager::computerStateChanged,
            this, &AppModel::handleComputerStateChanged);

    const QVector<QSharedPointer<NvComputer>> computers = m_ComputerManager->getComputers();
    for (const QSharedPointer<NvComputer>& computer : computers) {
        if (computer->uuid == computerUuid) {
            m_Computer = computer;
            break;
        }
    }

    Q_ASSERT(!m_Computer.isNull());
    if (m_Computer.isNull()) {
        return;
    }

    QVector<NvApp> appList;
    {
        QReadLocker lock(&m_Computer->lock);
        m_CurrentGameId = m_Computer->currentGameId;
        appList = m_Computer->appList;
    }

    m_PlayHistory = PlayHistory::load(m_Computer->uuid);
    updateAppList(appList);
}

int AppModel::getRunningAppId()
{
    return m_CurrentGameId;
}

QString AppModel::getRunningAppName()
{
    if (m_CurrentGameId != 0) {
        for (int i = 0; i < m_AllApps.count(); i++) {
            if (m_AllApps[i].id == m_CurrentGameId) {
                return m_AllApps[i].name;
            }
        }
    }

    return nullptr;
}

Session* AppModel::createSessionForApp(int appId)
{
    for (const NvApp& candidate : std::as_const(m_AllApps)) {
        if (candidate.id == appId) {
            NvApp app = candidate;
            return new Session(m_Computer, app);
        }
    }

    return nullptr;
}

int AppModel::getDirectLaunchAppIndex()
{
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        if (m_VisibleApps[i].directLaunch) {
            return i;
        }
    }

    return -1;
}

int AppModel::rowCount(const QModelIndex &parent) const
{
    // For list models only the root node (an invalid parent) should return the list's size. For all
    // other (valid) parents, rowCount() should return 0 so that it does not become a tree model.
    if (parent.isValid())
        return 0;

    return m_VisibleApps.count();
}

QVariant AppModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid())
        return QVariant();

    Q_ASSERT(index.row() >= 0 && index.row() < m_VisibleApps.count());
    NvApp app = m_VisibleApps.at(index.row());

    switch (role)
    {
    case NameRole:
        return app.name;
    case RunningRole:
        return m_CurrentGameId == app.id;
    case BoxArtRole:
        // FIXME: const-correctness
        return const_cast<BoxArtManager&>(m_BoxArtManager).loadBoxArt(m_Computer, app);
    case HiddenRole:
        return app.hidden;
    case AppIdRole:
        return app.id;
    case DirectLaunchRole:
        return app.directLaunch;
    case AppCollectorGameRole:
        return app.isAppCollectorGame;
    case LastPlayedRole:
        return historyForApp(app).lastPlayedMs;
    case PlayTimeRole:
        return historyForApp(app).playTimeSecs;
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> AppModel::roleNames() const
{
    QHash<int, QByteArray> names;

    names[NameRole] = "name";
    names[RunningRole] = "running";
    names[BoxArtRole] = "boxart";
    names[HiddenRole] = "hidden";
    names[AppIdRole] = "appid";
    names[DirectLaunchRole] = "directLaunch";
    names[AppCollectorGameRole] = "appCollectorGame";
    names[LastPlayedRole] = "lastPlayed";
    names[PlayTimeRole] = "playTime";

    return names;
}

void AppModel::quitRunningApp()
{
    m_ComputerManager->quitRunningApp(m_Computer);
}

bool AppModel::isAppCurrentlyVisible(const NvApp& app)
{
    for (const NvApp& visibleApp : std::as_const(m_VisibleApps)) {
        if (app.id == visibleApp.id) {
            return true;
        }
    }

    return false;
}

QVector<NvApp> AppModel::getVisibleApps(const QVector<NvApp>& appList)
{
    QVector<NvApp> visibleApps;

    for (const NvApp& app : appList) {
        // Don't immediately hide games that were previously visible. This
        // allows users to easily uncheck the "Hide App" checkbox if they
        // check it by mistake.
        if (m_ShowHiddenGames || !app.hidden || isAppCurrentlyVisible(app)) {
            visibleApps.append(app);
        }
    }

    sortApps(visibleApps);
    return visibleApps;
}

void AppModel::sortApps(QVector<NvApp>& appList) const
{
    // NvComputer already sorts the app list by name. We use a stable sort here to
    // preserve that order for ties, such as apps that have never been played.
    switch (StreamingPreferences::get()->appSortMode)
    {
    case StreamingPreferences::ASM_RECENTLY_PLAYED:
        std::stable_sort(appList.begin(), appList.end(), [this](const NvApp& app1, const NvApp& app2) {
            return historyForApp(app1).lastPlayedMs >
                    historyForApp(app2).lastPlayedMs;
        });
        break;
    case StreamingPreferences::ASM_MOST_PLAYED:
        std::stable_sort(appList.begin(), appList.end(), [this](const NvApp& app1, const NvApp& app2) {
            return historyForApp(app1).playTimeSecs >
                    historyForApp(app2).playTimeSecs;
        });
        break;
    case StreamingPreferences::ASM_NAME:
    default:
        break;
    }
}

PlayHistory::Entry AppModel::historyForApp(const NvApp& app) const
{
    return m_PlayHistory.value(PlayHistory::keyForApp(app.name));
}

NvApp AppModel::featuredApp() const
{
    NvApp mostRecentApp;
    qint64 mostRecentMs = 0;

    for (const NvApp& app : m_AllApps) {
        if (m_CurrentGameId != 0 && app.id == m_CurrentGameId) {
            return app;
        }

        const qint64 lastPlayedMs = historyForApp(app).lastPlayedMs;
        if (lastPlayedMs > mostRecentMs && (m_ShowHiddenGames || !app.hidden)) {
            mostRecentApp = app;
            mostRecentMs = lastPlayedMs;
        }
    }

    return mostRecentApp;
}

QUrl AppModel::getBoxArt(int appId)
{
    for (const NvApp& candidate : std::as_const(m_AllApps)) {
        if (candidate.id == appId) {
            NvApp app = candidate;
            return m_BoxArtManager.loadBoxArt(m_Computer, app);
        }
    }

    return QUrl();
}

QColor AppModel::getBoxArtTint(const QUrl& boxArt)
{
    auto it = m_BoxArtTints.constFind(boxArt);
    if (it != m_BoxArtTints.constEnd()) {
        return *it;
    }

    // Default to the surface color from Theme.qml
    QColor tint(0x1A, 0x1F, 0x27);

    if (boxArt.isLocalFile()) {
        QImageReader reader(boxArt.toLocalFile());
        reader.setScaledSize(QSize(24, 32));
        const QImage image = reader.read().convertToFormat(QImage::Format_RGB32);

        // Weight pixels by their colorfulness, since a plain
        // average turns most images into the same muddy gray.
        qint64 r = 0, g = 0, b = 0, totalWeight = 0;
        for (int y = 0; y < image.height(); y++) {
            for (int x = 0; x < image.width(); x++) {
                const QRgb pixel = image.pixel(x, y);
                const int max = qMax(qRed(pixel), qMax(qGreen(pixel), qBlue(pixel)));
                const int min = qMin(qRed(pixel), qMin(qGreen(pixel), qBlue(pixel)));
                const int weight = max - min + 1;
                r += qRed(pixel) * weight;
                g += qGreen(pixel) * weight;
                b += qBlue(pixel) * weight;
                totalWeight += weight;
            }
        }

        if (totalWeight > 0) {
            const QColor average(int(r / totalWeight), int(g / totalWeight), int(b / totalWeight));
            tint = QColor::fromHsv(average.hsvHue(), qMin(average.hsvSaturation(), 110), 52);
        }
    }

    m_BoxArtTints.insert(boxArt, tint);
    return tint;
}

void AppModel::handleSortModeChanged()
{
    // Always start from the name-sorted list to ensure ties are ordered by name
    const QVector<NvApp> newVisibleList = getVisibleApps(m_AllApps);
    Q_ASSERT(newVisibleList.count() == m_VisibleApps.count());

    // Move the existing rows rather than resetting the model, so the view
    // keeps the current selection and doesn't have to reload the box art.
    for (int i = 0; i < newVisibleList.count(); i++) {
        for (int j = i; j < m_VisibleApps.count(); j++) {
            if (m_VisibleApps.at(j).id == newVisibleList.at(i).id) {
                if (i != j) {
                    beginMoveRows(QModelIndex(), j, j, QModelIndex(), i);
                    m_VisibleApps.move(j, i);
                    endMoveRows();
                }
                break;
            }
        }
    }
}

void AppModel::reloadPlayHistory()
{
    if (m_Computer.isNull()) {
        return;
    }

    m_PlayHistory = PlayHistory::load(m_Computer->uuid);
    handleSortModeChanged();

    if (!m_VisibleApps.isEmpty()) {
        emit dataChanged(createIndex(0, 0),
                         createIndex(m_VisibleApps.count() - 1, 0),
                         QVector<int>() << LastPlayedRole << PlayTimeRole);
    }
    emit featuredAppChanged();
}

void AppModel::updateAppList(QVector<NvApp> newList)
{
    m_AllApps = newList;

    QVector<NvApp> newVisibleList = getVisibleApps(newList);

    // Process removals and updates first, keeping remaining entries in the
    // relative order of newVisibleList so the insertion pass reproduces its
    // exact ordering (including name ties).
    int lastNewIndex = -1;
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        const NvApp& existingApp = m_VisibleApps.at(i);

        bool found = false;
        for (int j = lastNewIndex + 1; j < newVisibleList.count(); j++) {
            const NvApp& newApp = newVisibleList.at(j);
            if (existingApp.id == newApp.id) {
                // If the sort key changed, remove it here and let the insertion
                // pass re-insert it at its new sorted position.
                if (existingApp.name.toLower() != newApp.name.toLower()) {
                    break;
                }

                // If the data changed, update it in our list
                if (existingApp != newApp) {
                    m_VisibleApps.replace(i, newApp);
                    emit dataChanged(createIndex(i, 0), createIndex(i, 0));
                }

                lastNewIndex = j;
                found = true;
                break;
            }
        }

        if (!found) {
            beginRemoveRows(QModelIndex(), i, i);
            m_VisibleApps.removeAt(i);
            endRemoveRows();
            i--;
        }
    }

    // Process additions now
    for (int i = 0; i < newVisibleList.count(); i++) {
        const NvApp& newApp = newVisibleList.at(i);
        if (i >= m_VisibleApps.count() || m_VisibleApps.at(i) != newApp) {
            beginInsertRows(QModelIndex(), i, i);
            m_VisibleApps.insert(i, newApp);
            endInsertRows();
        }
    }

    Q_ASSERT(newVisibleList == m_VisibleApps);

    emit featuredAppChanged();
}

void AppModel::setAppHidden(int appIndex, bool hidden)
{
    Q_ASSERT(appIndex >= 0 && appIndex < m_VisibleApps.count());
    int appId = m_VisibleApps.at(appIndex).id;

    {
        QWriteLocker lock(&m_Computer->lock);

        for (NvApp& app : m_Computer->appList) {
            if (app.id == appId) {
                app.hidden = hidden;
                break;
            }
        }
    }

    m_ComputerManager->clientSideAttributeUpdated(m_Computer);
}

void AppModel::setAppDirectLaunch(int appIndex, bool directLaunch)
{
    Q_ASSERT(appIndex >= 0 && appIndex < m_VisibleApps.count());
    int appId = m_VisibleApps.at(appIndex).id;

    {
        QWriteLocker lock(&m_Computer->lock);

        for (NvApp& app : m_Computer->appList) {
            if (directLaunch) {
                // We must clear direct launch from all other apps
                // to set it on the new app.
                app.directLaunch = app.id == appId;
            }
            else if (app.id == appId) {
                // If we're clearing direct launch, we're done once we
                // find our matching app ID.
                app.directLaunch = false;
                break;
            }
        }
    }

    m_ComputerManager->clientSideAttributeUpdated(m_Computer);
}

void AppModel::handleComputerStateChanged(QSharedPointer<NvComputer> computer)
{
    // Ignore updates for computers that aren't ours
    if (computer != m_Computer) {
        return;
    }

    NvComputer::ComputerState state;
    NvComputer::PairState pairState;
    QVector<NvApp> appList;
    int currentGameId;
    {
        QReadLocker lock(&m_Computer->lock);
        state = m_Computer->state;
        pairState = m_Computer->pairState;
        appList = m_Computer->appList;
        currentGameId = m_Computer->currentGameId;
    }

    // If the computer has gone offline or we've been unpaired,
    // signal the UI so we can go back to the PC view.
    if (state == NvComputer::CS_OFFLINE ||
            pairState == NvComputer::PS_NOT_PAIRED) {
        emit computerLost();
        return;
    }

    // First, process additions/removals from the app list. This
    // is required because the new game may now be running, so
    // we can't check that first.
    if (appList != m_AllApps) {
        updateAppList(appList);
    }

    // Finally, process changes to the active app
    if (currentGameId != m_CurrentGameId) {
        int oldGameId = m_CurrentGameId;
        m_CurrentGameId = currentGameId;

        // First, invalidate the running state of newly running game
        for (int i = 0; i < m_VisibleApps.count(); i++) {
            if (m_VisibleApps[i].id == m_CurrentGameId) {
                emit dataChanged(createIndex(i, 0),
                                 createIndex(i, 0),
                                 QVector<int>() << RunningRole);
                break;
            }
        }

        // Next, invalidate the running state of the old game (if it exists)
        if (oldGameId != 0) {
            for (int i = 0; i < m_VisibleApps.count(); i++) {
                if (m_VisibleApps[i].id == oldGameId) {
                    emit dataChanged(createIndex(i, 0),
                                     createIndex(i, 0),
                                     QVector<int>() << RunningRole);
                    break;
                }
            }
        }

        emit featuredAppChanged();
    }
}

void AppModel::handleBoxArtLoaded(QSharedPointer<NvComputer> computer, NvApp app, QUrl /* image */)
{
    Q_ASSERT(computer == m_Computer);

    int index = -1;
    for (int i = 0; i < m_VisibleApps.count(); i++) {
        if (m_VisibleApps.at(i).id == app.id) {
            index = i;
            break;
        }
    }

    emit featuredAppChanged();

    // Make sure we're not delivering a callback to an app that's already been removed
    if (index >= 0) {
        // Let our view know the box art data has changed for this app
        emit dataChanged(createIndex(index, 0),
                         createIndex(index, 0),
                         QVector<int>() << BoxArtRole);
    }
    else {
        qWarning() << "App not found for box art callback:" << app.name;
    }
}
