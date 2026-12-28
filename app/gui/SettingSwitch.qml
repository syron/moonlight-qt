import QtQuick 2.9
import QtQuick.Controls 2.12

import Theme 1.0

Switch {
    id: control

    property string help

    width: parent.width
    height: Math.max(72, textColumn.implicitHeight + 28)
    leftPadding: 24
    rightPadding: 24 + indicator.width + 16
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true

    // The full text is in the tooltip if it doesn't fit
    ToolTip.delay: 1000
    ToolTip.timeout: 10000
    ToolTip.visible: hovered && helpLabel.truncated
    ToolTip.text: help

    indicator: Rectangle {
        x: control.width - width - 24
        anchors.verticalCenter: parent.verticalCenter
        width: 56
        height: 32
        radius: 16
        color: control.checked ? Theme.accent : "#3A4350"
        opacity: control.enabled ? 1.0 : 0.5

        Rectangle {
            x: control.checked ? parent.width - width - 4 : 4
            y: 4
            width: 24
            height: 24
            radius: 12
            color: control.checked ? Theme.accentText : "#DCE3EC"

            Behavior on x {
                NumberAnimation { duration: 100 }
            }
        }
    }

    contentItem: Item {
        opacity: control.enabled ? 1.0 : 0.5

        Column {
            id: textColumn
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Label {
                width: parent.width
                text: control.text
                font.pixelSize: 17
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }

            Label {
                id: helpLabel
                width: parent.width
                visible: text !== ""
                text: control.help.replace(/\n+/g, " ")
                color: Theme.mutedText
                font.pixelSize: 15
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }
    }

    background: Rectangle {
        radius: 18
        color: Theme.surface

        FocusRing {
            gap: 0
            visible: control.visualFocus
        }
    }
}
