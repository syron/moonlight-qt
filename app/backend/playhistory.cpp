#include "playhistory.h"

#include <QDateTime>
#include <QSettings>

#define SER_PLAYHISTORY "playhistory"
#define SER_APPNAME "name"
#define SER_LASTPLAYED "lastplayed"
#define SER_PLAYTIME "playtime"

static QString arrayNameForHost(const QString& computerUuid)
{
    return QString(SER_PLAYHISTORY) + "/" + computerUuid;
}

QString PlayHistory::keyForApp(const QString& appName)
{
    return appName.toLower();
}

QHash<QString, PlayHistory::Entry> PlayHistory::load(const QString& computerUuid)
{
    QHash<QString, Entry> entries;
    QSettings settings;

    int count = settings.beginReadArray(arrayNameForHost(computerUuid));
    for (int i = 0; i < count; i++) {
        settings.setArrayIndex(i);

        Entry entry;
        entry.lastPlayedMs = settings.value(SER_LASTPLAYED).toLongLong();
        entry.playTimeSecs = settings.value(SER_PLAYTIME).toLongLong();
        entries.insert(settings.value(SER_APPNAME).toString(), entry);
    }
    settings.endArray();

    return entries;
}

void PlayHistory::save(const QString& computerUuid, const QHash<QString, Entry>& entries)
{
    QSettings settings;

    settings.remove(arrayNameForHost(computerUuid));
    settings.beginWriteArray(arrayNameForHost(computerUuid));
    int i = 0;
    for (auto it = entries.cbegin(); it != entries.cend(); ++it) {
        settings.setArrayIndex(i++);
        settings.setValue(SER_APPNAME, it.key());
        settings.setValue(SER_LASTPLAYED, it.value().lastPlayedMs);
        settings.setValue(SER_PLAYTIME, it.value().playTimeSecs);
    }
    settings.endArray();
}

void PlayHistory::recordSessionStart(const QString& computerUuid, const QString& appName)
{
    QHash<QString, Entry> entries = load(computerUuid);
    entries[keyForApp(appName)].lastPlayedMs = QDateTime::currentMSecsSinceEpoch();
    save(computerUuid, entries);
}

void PlayHistory::recordSessionEnd(const QString& computerUuid, const QString& appName, qint64 durationSecs)
{
    QHash<QString, Entry> entries = load(computerUuid);
    Entry& entry = entries[keyForApp(appName)];
    entry.lastPlayedMs = QDateTime::currentMSecsSinceEpoch();
    entry.playTimeSecs += durationSecs;
    save(computerUuid, entries);
}

void PlayHistory::remove(const QString& computerUuid)
{
    QSettings settings;
    settings.remove(arrayNameForHost(computerUuid));
}
