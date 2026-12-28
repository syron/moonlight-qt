import QtQuick 2.0
import QtQuick.Controls 2.5
import QtQuick.Controls.Material 2.2

import Theme 1.0

Dialog {
    modal: true
    Material.background: Theme.surface

    // The default of the dark theme is nearly white
    Overlay.modal: Rectangle {
        color: "#A0000000"
    }

    background: Rectangle {
        radius: Theme.cardRadius
        color: Theme.surface
        border.color: Theme.raised
    }

    footer: DialogButtonBox {
        visible: count > 0
        background: Item {}
    }

    anchors.centerIn: Overlay.overlay

    onClosed: {
        // We must force focus back to the last item. If we don't,
        // gamepad and keyboard navigation will break after a
        // dialog appears.
        stackView.forceActiveFocus()
    }
}
