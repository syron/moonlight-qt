import QtQuick 2.0
import QtQuick.Controls 2.2

ItemDelegate {
    property GridView grid

    // The grid's first item has focus before the user has selected anything, and the
    // controls above the grid can have focus too, so we have to check both of these.
    readonly property bool isCurrent: grid.currentItem === this
    highlighted: activeFocus && isCurrent

    Keys.onLeftPressed: {
        isCurrent ? grid.moveCurrentIndexLeft() : grid.focusFirstControl()
    }
    Keys.onRightPressed: {
        isCurrent ? grid.moveCurrentIndexRight() : grid.focusFirstControl()
    }
    Keys.onDownPressed: {
        isCurrent ? grid.moveCurrentIndexDown() : grid.focusFirstControl()
    }
    Keys.onUpPressed: {
        if (!isCurrent) {
            grid.focusFirstControl()
            return
        }

        grid.moveCurrentIndexUp()

        // If we've reached the top of the grid, move focus to the controls above it
        if (grid.currentItem === this && !grid.focusHeader()) {
            settingsButton.forceActiveFocus(Qt.TabFocus)
        }
    }
    Keys.onReturnPressed: {
        isCurrent ? clicked() : grid.focusFirstControl()
    }
    Keys.onEnterPressed: {
        isCurrent ? clicked() : grid.focusFirstControl()
    }
}
