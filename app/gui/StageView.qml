import QtQuick 2.9
import QtQuick.Controls 2.2

import Theme 1.0

// Full window status display for starting, resuming, and quitting games
Rectangle {
    id: stageView

    property alias title: titleLabel.text
    property alias stage: stageLabel.text
    property alias spinning: spinner.visible
    property alias boxArt: cover.source
    property bool contentVisible: true

    // The keys and gamepad buttons that disconnect the stream
    property var disconnectKeys: []
    property var disconnectButtons: []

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

    Column {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: compact ? 24 : 40
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        visible: contentVisible

        KeyHint {
            anchors.horizontalCenter: parent.horizontalCenter
            label: qsTr("End the stream with")
            keys: disconnectButtons
            keyColor: Qt.lighter(stageView.color, 1.7)
        }

        KeyHint {
            anchors.horizontalCenter: parent.horizontalCenter
            label: disconnectButtons.length > 0 ? qsTr("or on the keyboard") : qsTr("End the stream with")
            keys: disconnectKeys
            keyColor: Qt.lighter(stageView.color, 1.7)
        }
    }
}
