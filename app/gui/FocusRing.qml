import QtQuick 2.9

import Theme 1.0

// Outlines the parent item when it has keyboard or gamepad focus
Rectangle {
    property int gap: 4
    property int parentRadius: parent.radius

    anchors.fill: parent
    anchors.margins: -gap
    radius: parentRadius + gap
    color: "transparent"
    border.width: 3
    border.color: Theme.accent
}
