import QtQuick 2.9
import QtQuick.Controls 2.2

// A grid of cards that stretch to fill the width of the view
GridView {
    property int minCardWidth: 180
    property int cardSpacing: 20
    property int sidePadding: width < 700 ? 20 : 40

    // Each cell has half the spacing on both sides of its card
    readonly property int sideInset: sidePadding - cardSpacing / 2
    readonly property real availableWidth: Math.max(minCardWidth + cardSpacing, width - 2 * sideInset)
    readonly property int itemsPerRow: Math.max(1, Math.floor(availableWidth / (minCardWidth + cardSpacing)))
    readonly property real cardWidth: cellWidth - cardSpacing

    cellWidth: Math.floor(availableWidth / itemsPerRow)
    leftMargin: sideInset
    rightMargin: sideInset
    boundsBehavior: Flickable.OvershootBounds

    // Stay at the top when the header changes size, like when the window is resized
    property bool wasAtBeginning: true
    onMovementEnded: wasAtBeginning = atYBeginning
    onContentYChanged: {
        if (moving || activeFocus) {
            wasAtBeginning = atYBeginning
        }
    }
    onOriginYChanged: {
        if (wasAtBeginning && !moving) {
            positionViewAtBeginning()
        }
    }

    // Moves focus to the controls above the grid. Returns false if there are none.
    function focusHeader() {
        if (headerItem && headerItem.takeFocus()) {
            positionViewAtBeginning()
            return true
        }

        return false
    }

    function focusCurrentItem() {
        if (count > 0) {
            if (currentIndex < 0) {
                currentIndex = 0
            }

            // The view only follows the current item when it changes
            positionViewAtIndex(currentIndex, GridView.Contain)
            currentItem.forceActiveFocus(Qt.TabFocus)
        }
    }

    function focusFirstControl() {
        if (!focusHeader()) {
            focusCurrentItem()
        }
    }

    // These are only used until something in the grid has focus
    Keys.onDownPressed: function(event) {
        if (currentIndex === -1) {
            focusFirstControl()
        }
        else {
            event.accepted = false
        }
    }
    Keys.onUpPressed: function(event) {
        if (currentIndex === -1) {
            settingsButton.forceActiveFocus(Qt.TabFocus)
        }
        else {
            event.accepted = false
        }
    }
}
