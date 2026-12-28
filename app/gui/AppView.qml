import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3

import AppModel 1.0
import ComputerManager 1.0
import SdlGamepadKeyNavigation 1.0
import StreamingPreferences 1.0
import Theme 1.0

CenteredGridView {
    property string computerUuid
    property AppModel appModel : createModel()
    property bool showHiddenGames
    property bool showGames

    id: appGrid
    focus: true
    activeFocusOnTab: true
    bottomMargin: 20

    // Box art, 2 lines of text, and spacing to the next row
    cellHeight: Math.round(cardWidth * 4 / 3) + 80

    // Set once we've given focus to something on behalf of a gamepad user
    property bool initialFocusDone: false

    // Set while we're away to stream a game
    property bool returningFromStream: false

    function launchOrResumeApp(appId, appName, quitExistingApp)
    {
        if (appGrid.StackView.status !== StackView.Active) {
            return
        }

        var runningId = appModel.getRunningAppId()
        if (runningId !== 0 && runningId !== appId) {
            if (quitExistingApp) {
                quitAppDialog.appName = appModel.getRunningAppName()
                quitAppDialog.segueToStream = true
                quitAppDialog.nextAppName = appName
                quitAppDialog.nextAppId = appId
                quitAppDialog.open()
            }

            return
        }

        var boxArt = appModel.getBoxArt(appId)
        var component = Qt.createComponent("StreamSegue.qml")
        returningFromStream = true
        stackView.push(component, {
                           "appName": appName,
                           "session": appModel.createSessionForApp(appId),
                           "isResume": runningId === appId,
                           "boxArt": boxArt,
                           "tint": appModel.getBoxArtTint(boxArt)
                       })
    }

    function quitRunningGame()
    {
        if (appGrid.StackView.status !== StackView.Active) {
            return
        }

        quitAppDialog.appName = appModel.getRunningAppName()
        quitAppDialog.segueToStream = false
        quitAppDialog.open()
    }

    function computerLost()
    {
        // Go back to the PC view on PC loss
        stackView.pop()
    }

    Component.onCompleted: {
        // Don't show any highlighted item until interacting with them.
        // We do this here instead of onActivated to avoid losing the user's
        // selection when backing out of a different page of the app.
        currentIndex = -1
    }

    StackView.onActivated: {
        appModel.computerLost.connect(computerLost)

        // We may be returning from a streaming session
        appModel.reloadPlayHistory()

        // Show the panel with the game that was just streamed, since the user may want
        // to resume or quit it. If the launch failed, the error dialog needs the focus.
        if (returningFromStream && !streamSegueErrorDialog.visible) {
            positionViewAtBeginning()
            wasAtBeginning = true
            focusFirstControl()
            initialFocusDone = true
        }
        returningFromStream = false

        // Highlight the first item if a gamepad is connected
        if (!initialFocusDone && SdlGamepadKeyNavigation.getConnectedGamepads() > 0) {
            focusFirstControl()
            initialFocusDone = true
        }

        if (!showGames && !showHiddenGames) {
            // Check if there's a direct launch app
            var directLaunchAppIndex = model.getDirectLaunchAppIndex();
            if (directLaunchAppIndex >= 0) {
                // Start the direct launch app if nothing else is running
                currentIndex = directLaunchAppIndex
                launchOrResumeApp(currentItem.appId, currentItem.appName, false)

                // Set showGames so we will not loop when the stream ends
                showGames = true
            }
        }
    }

    StackView.onDeactivating: {
        appModel.computerLost.disconnect(computerLost)
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import AppModel 1.0; AppModel {}', appGrid, '')
        model.initialize(ComputerManager, computerUuid, showHiddenGames)
        return model
    }

    model: appModel

    header: Item {
        // Called when navigating up from the grid or down from the toolbar
        function takeFocus() {
            if (featuredPanel.visible) {
                playButton.forceActiveFocus(Qt.TabFocus)
                return true
            }
            return focusSortButtons()
        }

        function focusSortButtons() {
            if (sortRow.visible) {
                for (var i = 0; i < sortRepeater.count; i++) {
                    if (sortRepeater.itemAt(i).selected) {
                        sortRepeater.itemAt(i).forceActiveFocus(Qt.TabFocus)
                        return true
                    }
                }
            }
            return false
        }

        // Use a smaller panel if there wouldn't be much room left for the grid
        readonly property bool compact: appGrid.height < 640 || appGrid.width < 800

        width: appGrid.width - 2 * appGrid.sideInset
        height: headerColumn.height + 20

        Column {
            id: headerColumn
            x: appGrid.cardSpacing / 2
            y: 8
            width: parent.width - appGrid.cardSpacing
            spacing: 28

            Rectangle {
                id: featuredPanel
                visible: appModel.featuredAppId !== 0
                width: parent.width
                height: featuredCover.height + (compact ? 40 : 56)
                radius: Theme.cardRadius
                color: appModel.getBoxArtTint(appModel.featuredAppBoxArt)

                CoverArt {
                    id: featuredCover
                    x: compact ? 20 : 28
                    anchors.verticalCenter: parent.verticalCenter
                    width: compact ? 111 : 189
                    height: compact ? 148 : 252
                    source: appModel.featuredAppBoxArt
                    name: appModel.featuredAppName
                    appCollectorGame: appModel.featuredAppCollectorGame
                    cornerColor: featuredPanel.color
                }

                Column {
                    anchors.left: featuredCover.right
                    anchors.leftMargin: compact ? 24 : 36
                    anchors.right: streamInfoButton.visible ? streamInfoButton.left : parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: compact ? 4 : 8

                    Label {
                        width: parent.width
                        text: appModel.featuredAppRunning ? qsTr("Running now") : qsTr("Last played")
                        color: Theme.accent
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Label {
                        width: parent.width
                        text: appModel.featuredAppName
                        textFormat: Text.PlainText
                        font.pixelSize: compact ? 30 : 48
                        font.weight: Font.Bold
                        font.letterSpacing: compact ? 0 : -0.8
                        wrapMode: Text.Wrap
                        maximumLineCount: compact ? 1 : 2
                        elide: Text.ElideRight
                    }

                    Label {
                        width: parent.width
                        visible: appModel.featuredAppLastPlayed > 0
                        text: qsTr("%1, %2 in total").arg(Theme.lastPlayedText(appModel.featuredAppLastPlayed))
                                                     .arg(Theme.playTimeText(appModel.featuredAppPlayTime))
                        color: "#CBCFD6"
                        font.pixelSize: 17
                        elide: Text.ElideRight
                    }

                    Item {
                        width: 1
                        height: compact ? 4 : 12
                    }

                    Row {
                        spacing: 12

                        PillButton {
                            id: playButton
                            primary: true
                            icon.source: "qrc:/res/play_arrow_FILL1_wght700_GRAD200_opsz48.svg"
                            text: appModel.featuredAppRunning ? qsTr("Resume") : qsTr("Play")
                            onClicked: launchOrResumeApp(appModel.featuredAppId, appModel.featuredAppName, true)

                            Keys.onUpPressed: settingsButton.forceActiveFocus(Qt.TabFocus)
                            Keys.onDownPressed: focusSortButtons()
                            Keys.onRightPressed: {
                                if (quitButton.visible) {
                                    quitButton.forceActiveFocus(Qt.TabFocus)
                                }
                                else if (streamInfoButton.visible) {
                                    streamInfoButton.forceActiveFocus(Qt.TabFocus)
                                }
                            }
                        }

                        PillButton {
                            id: quitButton
                            visible: appModel.featuredAppRunning
                            fillColor: Qt.lighter(featuredPanel.color, 1.6)
                            text: qsTr("Quit Game")
                            onClicked: quitRunningGame()

                            Keys.onUpPressed: settingsButton.forceActiveFocus(Qt.TabFocus)
                            Keys.onDownPressed: focusSortButtons()
                            Keys.onLeftPressed: playButton.forceActiveFocus(Qt.TabFocus)
                            Keys.onRightPressed: {
                                if (streamInfoButton.visible) {
                                    streamInfoButton.forceActiveFocus(Qt.TabFocus)
                                }
                            }
                        }
                    }
                }

                // Shows the current stream settings and leads to the settings page
                AbstractButton {
                    id: streamInfoButton
                    visible: appGrid.width >= 1000
                    anchors.right: parent.right
                    anchors.rightMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    activeFocusOnTab: true
                    hoverEnabled: true
                    padding: 16

                    Accessible.name: qsTr("Settings")

                    onClicked: settingsButton.activate()

                    contentItem: Column {
                        spacing: 2

                        Label {
                            text: qsTr("%1 × %2, %3 FPS").arg(StreamingPreferences.width)
                                                         .arg(StreamingPreferences.height)
                                                         .arg(StreamingPreferences.fps)
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }

                        Label {
                            text: (StreamingPreferences.enableHdr ? qsTr("HDR on, %1 Mbps") : qsTr("HDR off, %1 Mbps"))
                                      .arg(StreamingPreferences.bitrateKbps / 1000)
                            color: "#CBCFD6"
                            font.pixelSize: 14
                        }
                    }

                    background: Rectangle {
                        radius: 14
                        color: Qt.lighter(featuredPanel.color, streamInfoButton.hovered ? 1.55 : 1.35)

                        FocusRing {
                            visible: streamInfoButton.visualFocus
                        }
                    }

                    Keys.onReturnPressed: clicked()
                    Keys.onEnterPressed: clicked()
                    Keys.onUpPressed: settingsButton.forceActiveFocus(Qt.TabFocus)
                    Keys.onDownPressed: focusSortButtons()
                    Keys.onLeftPressed: (quitButton.visible ? quitButton : playButton).forceActiveFocus(Qt.TabFocus)
                }
            }

            Item {
                id: sortRow
                visible: appGrid.count > 0
                width: parent.width
                height: sortGroup.height

                Label {
                    anchors.left: parent.left
                    anchors.right: sortGroup.left
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("All games")
                    font.pixelSize: 26
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Rectangle {
                    id: sortGroup
                    anchors.right: parent.right
                    width: sortButtons.width + 8
                    height: sortButtons.height + 8
                    radius: height / 2
                    color: Theme.surface

                    Row {
                        id: sortButtons
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            id: sortRepeater
                            model: [
                                { "text": qsTr("Recently played"), "mode": StreamingPreferences.ASM_RECENTLY_PLAYED },
                                { "text": qsTr("Most played"), "mode": StreamingPreferences.ASM_MOST_PLAYED },
                                { "text": qsTr("Name"), "mode": StreamingPreferences.ASM_NAME }
                            ]

                            SegmentButton {
                                text: modelData.text
                                selected: StreamingPreferences.appSortMode === modelData.mode

                                onClicked: {
                                    StreamingPreferences.appSortMode = modelData.mode
                                    StreamingPreferences.save()
                                }

                                Keys.onLeftPressed: {
                                    if (index > 0) {
                                        sortRepeater.itemAt(index - 1).forceActiveFocus(Qt.TabFocus)
                                    }
                                }
                                Keys.onRightPressed: {
                                    if (index < sortRepeater.count - 1) {
                                        sortRepeater.itemAt(index + 1).forceActiveFocus(Qt.TabFocus)
                                    }
                                }
                                Keys.onUpPressed: {
                                    if (featuredPanel.visible) {
                                        playButton.forceActiveFocus(Qt.TabFocus)
                                    }
                                    else {
                                        settingsButton.forceActiveFocus(Qt.TabFocus)
                                    }
                                }
                                Keys.onDownPressed: appGrid.focusCurrentItem()
                            }
                        }
                    }
                }
            }
        }
    }

    delegate: NavigableItemDelegate {
        id: appDelegate
        width: appGrid.cellWidth
        height: appGrid.cellHeight
        padding: 0
        grid: appGrid

        property alias appContextMenu: appContextMenuLoader.item
        readonly property int appId: model.appid
        readonly property string appName: model.name

        Accessible.name: model.name

        // The card itself shows the focus and hover states
        background: Item {}

        CoverArt {
            id: appIcon
            x: appGrid.cardSpacing / 2
            y: 4
            width: appGrid.cardWidth
            height: Math.round(width * 4 / 3)
            source: model.boxart
            name: model.name
            appCollectorGame: model.appCollectorGame

            // Dim the app if it's hidden
            artOpacity: model.hidden ? 0.4 : 1.0
        }

        Rectangle {
            anchors.fill: appIcon
            radius: Theme.coverRadius
            color: "white"
            opacity: appDelegate.down ? 0.16 : appDelegate.hovered ? 0.08 : 0
        }

        Rectangle {
            visible: model.running
            anchors.left: appIcon.left
            anchors.top: appIcon.top
            anchors.margins: 10
            width: runningLabel.implicitWidth + 20
            height: 28
            radius: 14
            color: Theme.accent

            Label {
                id: runningLabel
                anchors.centerIn: parent
                text: qsTr("Running")
                color: Theme.accentText
                font.pixelSize: 14
                font.weight: Font.Bold
            }
        }

        FocusRing {
            visible: appDelegate.highlighted
            anchors.fill: appIcon
            parentRadius: Theme.coverRadius
        }

        Label {
            id: appNameText
            anchors.left: appIcon.left
            anchors.right: appIcon.right
            anchors.top: appIcon.bottom
            anchors.topMargin: 10
            text: model.name
            textFormat: Text.PlainText
            color: model.hidden ? Theme.mutedText : Theme.text
            font.pixelSize: 16
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Label {
            anchors.left: appIcon.left
            anchors.right: appIcon.right
            anchors.top: appNameText.bottom
            anchors.topMargin: 2
            text: model.lastPlayed > 0 && StreamingPreferences.appSortMode === StreamingPreferences.ASM_MOST_PLAYED ?
                      Theme.playTimeText(model.playTime) : Theme.lastPlayedText(model.lastPlayed)
            color: Theme.mutedText
            font.pixelSize: 14
            elide: Text.ElideRight
        }

        // Display a tooltip with the full name if it's truncated
        ToolTip.text: model.name
        ToolTip.delay: 1000
        ToolTip.timeout: 5000
        ToolTip.visible: (hovered || highlighted) && appNameText.truncated

        onClicked: {
            if (model.running) {
                // Let the user choose between resuming and quitting. We use open()
                // instead of popup(), because this may be keyboard/gamepad driven.
                appContextMenu.open()
            }
            else {
                launchOrResumeApp(model.appid, model.name, true)
            }
        }

        onPressAndHold: {
            // popup() ensures the menu appears under the mouse cursor
            if (appContextMenu.popup) {
                appContextMenu.popup()
            }
            else {
                // Qt 5.9 doesn't have popup()
                appContextMenu.open()
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton;
            onClicked: {
                parent.pressAndHold()
            }
        }

        Keys.onMenuPressed: {
            // This will be keyboard/gamepad driven so use open() instead of popup()
            appContextMenu.open()
        }

        Loader {
            id: appContextMenuLoader
            asynchronous: true
            sourceComponent: NavigableMenu {
                id: appContextMenu
                initiator: appContextMenuLoader.parent
                NavigableMenuItem {
                    text: model.running ? qsTr("Resume Game") : qsTr("Launch Game")
                    onTriggered: launchOrResumeApp(model.appid, model.name, true)
                }
                NavigableMenuItem {
                    text: qsTr("Quit Game")
                    onTriggered: quitRunningGame()
                    visible: model.running
                }
                NavigableMenuItem {
                    checkable: true
                    checked: model.directLaunch
                    text: qsTr("Direct Launch")
                    onTriggered: appModel.setAppDirectLaunch(model.index, !model.directLaunch)
                    enabled: !model.hidden

                    ToolTip.text: qsTr("Launch this app immediately when the host is selected, bypassing the app selection grid.")
                    ToolTip.delay: 1000
                    ToolTip.timeout: 3000
                    ToolTip.visible: hovered
                }
                NavigableMenuItem {
                    checkable: true
                    checked: model.hidden
                    text: qsTr("Hide Game")
                    onTriggered: appModel.setAppHidden(model.index, !model.hidden)
                    enabled: model.hidden || (!model.running && !model.directLaunch)

                    ToolTip.text: qsTr("Hide this game from the app grid. To access hidden games, right-click on the host and choose %1.").arg(qsTr("View All Apps"))
                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 640)
        visible: appGrid.count === 0
        text: qsTr("This computer doesn't seem to have any applications or some applications are hidden")
        font.pixelSize: 20
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
    }

    NavigableMessageDialog {
        id: quitAppDialog
        property string appName : ""
        property bool segueToStream : false
        property string nextAppName: ""
        property int nextAppId: 0
        text:qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        standardButtons: Dialog.Yes | Dialog.No

        function quitApp() {
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName,
                          "boxArt": appModel.getBoxArt(appModel.getRunningAppId()),
                          "tint": appModel.getBoxArtTint(appModel.getBoxArt(appModel.getRunningAppId())),
                          "quitRunningAppFn": function() { appModel.quitRunningApp() }}
            if (segueToStream) {
                var nextSession = appModel.createSessionForApp(nextAppId)
                if (nextSession !== null) {
                    // Store the session and app name if we're going to stream after
                    // successfully quitting the old app.
                    params.nextAppName = nextAppName
                    params.nextSession = nextSession
                    params.nextBoxArt = appModel.getBoxArt(nextAppId)
                    params.nextTint = appModel.getBoxArtTint(params.nextBoxArt)
                }
                else {
                    params.nextAppName = null
                    params.nextSession = null
                }
            }
            else {
                params.nextAppName = null
                params.nextSession = null
            }

            returningFromStream = segueToStream
            stackView.push(component, params)
        }

        onAccepted: quitApp()
    }

    ScrollBar.vertical: ScrollBar {}
}
