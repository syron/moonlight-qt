import QtQuick 2.9
import QtQuick.Controls 2.12

import Theme 1.0

// One of the choices in a group, where exactly one is selected
AbstractButton {
    id: control

    property bool selected: false
    property int radius: 22
    property int textAlignment: Text.AlignHCenter

    activeFocusOnTab: true
    implicitWidth: label.implicitWidth + leftPadding + rightPadding
    implicitHeight: 44
    leftPadding: 18
    rightPadding: 18
    hoverEnabled: true

    contentItem: Label {
        id: label
        text: control.text
        color: control.selected || control.hovered ? Theme.text : Theme.mutedText
        font.pixelSize: 16
        font.weight: Font.DemiBold
        horizontalAlignment: control.textAlignment
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: control.radius
        color: control.selected ? Theme.selected : "transparent"

        FocusRing {
            gap: 0
            visible: control.visualFocus
        }
    }

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
