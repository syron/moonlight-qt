import QtQuick 2.9
import QtQuick.Controls 2.2

import StreamingPreferences 1.0

NavigableMenuItem {
    property int sortMode

    checkable: true
    checked: StreamingPreferences.appSortMode === sortMode

    onTriggered: {
        StreamingPreferences.appSortMode = sortMode
        StreamingPreferences.save()

        // Clicking toggles the check mark and breaks the binding, so restore it
        checked = Qt.binding(function() { return StreamingPreferences.appSortMode === sortMode })
    }
}
