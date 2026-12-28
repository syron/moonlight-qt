import QtQuick 2.0
import QtQuick.Controls 2.2

import Theme 1.0

ToolButton {
    id: control

    property string iconSource

    activeFocusOnTab: true

    icon.source: iconSource
    icon.width: 22
    icon.height: 22
    icon.color: Theme.text

    implicitWidth: 44
    implicitHeight: 44

    background: Rectangle {
        radius: height / 2
        color: control.hovered || control.down ? Theme.raised : Theme.surface

        FocusRing {
            visible: control.visualFocus
        }
    }

    function activate() {
        if (visible && enabled) {
            clicked()
        }
    }

    Keys.onReturnPressed: {
        activate()
    }

    Keys.onEnterPressed: {
        activate()
    }

    Keys.onRightPressed: {
        nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocus)
    }

    Keys.onLeftPressed: {
        nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocus)
    }
}
