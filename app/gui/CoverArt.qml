import QtQuick 2.9
import QtQuick.Controls 2.2

import Theme 1.0

Item {
    id: cover

    property alias source: image.source
    property string name
    property bool appCollectorGame: false
    property real artOpacity: 1.0
    property int radius: Theme.coverRadius

    // Color of whatever is behind this item
    property color cornerColor: Theme.background

    // Nearly all of Nvidia's official box art does not match the dimensions of placeholder
    // images, however the one known exception is Overcooked. Therefore, we only execute
    // the GFE placeholder image size checks for app collector apps (manually added GFE
    // apps and non-Nvidia hosts like Sunshine), since officially supported GFE games
    // always have box art. Our own no_app_image.png fallback is always a placeholder.
    readonly property bool isPlaceholder:
        image.status !== Image.Ready ||
        (image.sourceSize.width === 200 && image.sourceSize.height === 266) || // Our no_app_image.png
        (appCollectorGame &&
         ((image.sourceSize.width === 130 && image.sourceSize.height === 180) || // GFE 2.0 placeholder image
          (image.sourceSize.width === 628 && image.sourceSize.height === 888)))  // GFE 3.0 placeholder image

    function placeholderHue() {
        var hash = 0
        for (var i = 0; i < name.length; i++) {
            hash = (hash * 31 + name.charCodeAt(i)) % 360
        }
        return hash / 360
    }

    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        mipmap: true
        visible: !cover.isPlaceholder
        opacity: cover.artOpacity
    }

    Rectangle {
        anchors.fill: parent
        visible: cover.isPlaceholder
        opacity: cover.artOpacity
        color: Qt.hsla(cover.placeholderHue(), 0.35, 0.26, 1.0)

        Label {
            anchors.centerIn: parent
            text: cover.name.charAt(0).toUpperCase()
            textFormat: Text.PlainText
            color: Qt.hsla(cover.placeholderHue(), 0.45, 0.78, 1.0)
            font.pixelSize: Math.max(1, cover.width * 0.45)
            font.weight: Font.Bold
        }
    }

    // Images can't have rounded corners without effects modules that differ between
    // Qt 5 and Qt 6, so we paint over the corners with a thick rounded border instead.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -cover.radius
        radius: cover.radius * 2
        color: "transparent"
        border.width: cover.radius
        border.color: cover.cornerColor
    }
}
