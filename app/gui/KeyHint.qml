import QtQuick 2.9
import QtQuick.Controls 2.2

// A label followed by the keys or buttons to press together
Row {
    property alias label: hintLabel.text
    property var keys: []
    property color keyColor

    spacing: 8
    visible: keys.length > 0

    Label {
        id: hintLabel
        anchors.verticalCenter: parent.verticalCenter
        rightPadding: 6
        color: "#DDE0E5"
        font.pixelSize: 17
    }

    Repeater {
        model: keys

        Rectangle {
            width: Math.max(height, keyLabel.implicitWidth + 24)
            height: 34
            radius: 8
            color: keyColor

            Label {
                id: keyLabel
                anchors.centerIn: parent
                text: modelData
                textFormat: Text.PlainText
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
        }
    }
}
