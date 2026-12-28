#pragma once

#include <QHash>
#include <QString>

// Hosts don't tell us when or how long apps were played, so we keep our own
// record of the streaming sessions from this client.
//
// This is stored separately from the host's app list, which is keyed by app ID.
// Sunshine-based hosts change an app's ID when its box art changes, so we key
// by name to avoid losing history when that happens.
class PlayHistory
{
public:
    struct Entry
    {
        qint64 lastPlayedMs = 0; // UTC, since the epoch. 0 if never played.
        qint64 playTimeSecs = 0;
    };

    // Returns all entries for this host, keyed by keyForApp()
    static QHash<QString, Entry> load(const QString& computerUuid);

    static QString keyForApp(const QString& appName);

    static void recordSessionStart(const QString& computerUuid, const QString& appName);

    static void recordSessionEnd(const QString& computerUuid, const QString& appName, qint64 durationSecs);

    static void remove(const QString& computerUuid);

private:
    static void save(const QString& computerUuid, const QHash<QString, Entry>& entries);
};
