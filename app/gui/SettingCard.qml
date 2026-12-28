import QtQuick 2.9
import QtQuick.Controls 2.2

import Theme 1.0

// A labeled row for a control that has no text of its own
Rectangle {
    property alias label: titleLabel.text
    default property alias controls: controlArea.data

    width: parent.width
    height: Math.max(72, titleLabel.implicitHeight + 28)
    radius: 18
    color: Theme.surface
    opacity: enabled ? 1.0 : 0.5

    Label {
        id: titleLabel
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.right: controlArea.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: 17
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
    }

    Item {
        id: controlArea
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(420, parent.width * 0.55)
        height: 44
    }
}
