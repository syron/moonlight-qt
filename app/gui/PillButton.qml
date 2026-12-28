import QtQuick 2.9
import QtQuick.Controls 2.12
import QtQuick.Controls.Material 2.12

import Theme 1.0

Button {
    id: control

    property bool primary: false
    property color fillColor: primary ? Theme.accent : Theme.selected

    activeFocusOnTab: true
    implicitHeight: 48
    topInset: 0
    bottomInset: 0
    leftPadding: 24
    rightPadding: 24
    font.pixelSize: 17
    font.weight: Font.DemiBold
    font.capitalization: Font.MixedCase
    icon.width: 22
    icon.height: 22
    icon.color: primary ? Theme.accentText : Theme.text
    Material.foreground: primary ? Theme.accentText : Theme.text

    background: Rectangle {
        radius: height / 2
        color: control.down ? Qt.darker(control.fillColor, 1.15) :
                              control.hovered ? Qt.lighter(control.fillColor, 1.12) : control.fillColor

        FocusRing {
            visible: control.visualFocus
        }
    }

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
