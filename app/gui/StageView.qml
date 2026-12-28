import QtQuick 2.9
import QtQuick.Controls 2.2

import Theme 1.0

// Full window status display for starting, resuming, and quitting games
Rectangle {
    property alias title: titleLabel.text
    property alias stage: stageLabel.text
    property alias spinning: spinner.visible
    property alias boxArt: cover.source
    property bool contentVisible: true

    // The keys that disconnect the stream, like "Ctrl+Alt+Shift+Q"
    property string disconnectKeys

    readonly property bool compact: width < 760 || height < 480

    color: Theme.background

    Row {
        anchors.centerIn: parent
        spacing: compact ? 28 : 56
        visible: contentVisible

        CoverArt {
            id: cover
            visible: source.toString() !== ""
            width: compact ? 135 : 270
            height: compact ? 180 : 360
            radius: 18
            name: title
            cornerColor: parent.parent.color
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(460, parent.parent.width - 80 - (cover.visible ? cover.width + parent.spacing : 0))
            spacing: 18

            Label {
                id: titleLabel
                width: parent.width
                textFormat: Text.PlainText
                font.pixelSize: compact ? 32 : 56
                font.weight: Font.Bold
                font.letterSpacing: -0.8
                lineHeight: 0.95
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            Row {
                width: parent.width
                spacing: 14

                BusyIndicator {
                    id: spinner
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44
                    running: visible
                }

                Label {
                    id: stageLabel
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (spinner.visible ? spinner.width + parent.spacing : 0)
                    textFormat: Text.PlainText
                    color: "#DDE0E5"
                    font.pixelSize: 20
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        visible: contentVisible && disconnectKeys !== ""

        Label {
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: 6
            text: qsTr("End the stream with")
            color: "#DDE0E5"
            font.pixelSize: 17
        }

        Repeater {
            model: disconnectKeys === "" ? [] : disconnectKeys.split("+")

            Rectangle {
                width: keyLabel.implicitWidth + 24
                height: 34
                radius: 8
                color: Qt.lighter(parent.parent.color, 1.7)

                Label {
                    id: keyLabel
                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
