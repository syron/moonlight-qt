pragma Singleton
import QtQuick 2.9

// Shared look of the GUI. This lives in its own directory, because it's registered as
// a singleton in main.cpp and must not be found by the implicit import of gui/ too.
QtObject {
    readonly property color background: "#0E1116"
    readonly property color surface: "#1A1F27"
    readonly property color raised: "#2B323D"
    readonly property color selected: "#343C48"
    readonly property color accent: "#F2E3B3"
    readonly property color accentText: "#14171C"
    readonly property color text: "#F1F3F6"
    readonly property color mutedText: "#A3ACB9"
    readonly property color online: "#7FD1A0"
    readonly property color attention: "#F4C95D"

    readonly property int cardRadius: 24
    readonly property int coverRadius: 14

    function lastPlayedText(lastPlayedMs) {
        if (lastPlayedMs <= 0) {
            return qsTr("Not played yet")
        }

        // Compare calendar days rather than elapsed time. We round because
        // days are 23 or 25 hours long when daylight saving time changes.
        var played = new Date(lastPlayedMs)
        var now = new Date()
        var days = Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate()) -
                               new Date(played.getFullYear(), played.getMonth(), played.getDate())) / 86400000)
        if (days <= 0) {
            return qsTr("Today")
        }
        else if (days === 1) {
            return qsTr("Yesterday")
        }
        else if (days < 14) {
            return qsTr("%1 days ago").arg(days)
        }
        else {
            return played.toLocaleDateString(Qt.locale(), Locale.ShortFormat)
        }
    }

    function playTimeText(seconds) {
        var minutes = Math.floor(seconds / 60)
        if (minutes < 1) {
            return qsTr("under 1 min")
        }
        else if (minutes < 60) {
            return qsTr("%1 min").arg(minutes)
        }
        else {
            return qsTr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60)
        }
    }
}
