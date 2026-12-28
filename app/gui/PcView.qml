import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3

import ComputerModel 1.0

import ComputerManager 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0
import SdlGamepadKeyNavigation 1.0
import Theme 1.0

CenteredGridView {
    property ComputerModel computerModel : createModel()

    id: pcGrid
    focus: true
    activeFocusOnTab: true
    bottomMargin: 20
    minCardWidth: 300
    cellHeight: 320 + cardSpacing
    objectName: qsTr("Computers")

    Component.onCompleted: {
        // Don't show any highlighted item until interacting with them.
        // We do this here instead of onActivated to avoid losing the user's
        // selection when backing out of a different page of the app.
        currentIndex = -1
    }

    // Note: Any initialization done here that is critical for streaming must
    // also be done in CliStartStreamSegue.qml, since this code does not run
    // for command-line initiated streams.
    StackView.onActivated: {
        // Setup signals on CM
        ComputerManager.computerAddCompleted.connect(addComplete)

        // We may be returning from a streaming session
        computerModel.reloadPlayHistory()

        // Highlight the first item if a gamepad is connected
        if (currentIndex === -1 && SdlGamepadKeyNavigation.getConnectedGamepads() > 0) {
            if (count > 0) {
                focusCurrentItem()
            }
            else {
                focusHeader()
            }
        }
    }

    StackView.onDeactivating: {
        ComputerManager.computerAddCompleted.disconnect(addComplete)
    }

    function pairingComplete(error)
    {
        // Ignore stale pairing completions if the dialog was already cancelled
        if (!pairDialog.pairingInProgress) {
            return
        }

        // Close the PIN dialog
        pairDialog.close()

        // Display a failed dialog if we got an error
        if (error !== undefined) {
            errorDialog.text = error
            errorDialog.helpText = ""
            errorDialog.open()
        }
    }

    function addComplete(success, detectedPortBlocking)
    {
        if (!success) {
            errorDialog.text = qsTr("Unable to connect to the specified PC.")

            if (detectedPortBlocking) {
                errorDialog.text += "\n\n" + qsTr("This PC's Internet connection is blocking Moonlight. Streaming over the Internet may not work while connected to this network.")
                errorDialog.helpText = ""
            }
            else {
                errorDialog.helpText = qsTr("Click the Help button for possible solutions.")
            }

            errorDialog.open()
        }
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import ComputerModel 1.0; ComputerModel {}', pcGrid, '')
        model.initialize(ComputerManager)
        model.pairingCompleted.connect(pairingComplete)
        model.connectionTestCompleted.connect(testConnectionDialog.connectionTestComplete)
        return model
    }

    Row {
        anchors.centerIn: parent
        spacing: 5
        visible: pcGrid.count === 0

        BusyIndicator {
            id: searchSpinner
            visible: StreamingPreferences.enableMdns
            running: visible
        }

        Label {
            height: searchSpinner.height
            elide: Label.ElideRight
            text: StreamingPreferences.enableMdns ? qsTr("Searching for compatible hosts on your local network...")
                                                  : qsTr("Automatic PC discovery is disabled. Add your PC manually.")
            font.pointSize: 20
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
        }
    }

    model: computerModel

    header: Item {
        // Called when navigating up from the grid or down from the toolbar
        function takeFocus() {
            addPcButton.forceActiveFocus(Qt.TabFocus)
            return true
        }

        width: pcGrid.width - 2 * pcGrid.sideInset
        height: 112

        Label {
            anchors.left: parent.left
            anchors.leftMargin: pcGrid.cardSpacing / 2
            anchors.right: addPcButton.left
            anchors.rightMargin: 16
            anchors.verticalCenter: addPcButton.verticalCenter
            text: qsTr("Choose a PC")
            font.pixelSize: pcGrid.width < 700 ? 30 : 44
            font.weight: Font.Bold
            font.letterSpacing: -0.8
            elide: Text.ElideRight
        }

        PillButton {
            id: addPcButton
            anchors.right: parent.right
            anchors.rightMargin: pcGrid.cardSpacing / 2
            y: 24
            fillColor: Theme.surface
            icon.source: "qrc:/res/add.svg"
            text: qsTr("Add PC")
            onClicked: addPcDialog.open()

            ToolTip.delay: 1000
            ToolTip.timeout: 3000
            ToolTip.visible: hovered
            ToolTip.text: qsTranslate("main", "Add PC manually") + (newPcShortcut.nativeText ? (" ("+newPcShortcut.nativeText+")") : "")

            Keys.onUpPressed: settingsButton.forceActiveFocus(Qt.TabFocus)
            Keys.onDownPressed: pcGrid.focusCurrentItem()
        }
    }

    footer: Label {
        visible: pcGrid.count > 0 && StreamingPreferences.enableMdns
        width: pcGrid.width - 2 * pcGrid.sideInset
        height: visible ? implicitHeight : 0
        leftPadding: pcGrid.cardSpacing / 2
        rightPadding: leftPadding
        text: qsTr("Moonlight is looking for more PCs on your network.")
        color: Theme.mutedText
        font.pixelSize: 16
        wrapMode: Text.Wrap
    }

    delegate: NavigableItemDelegate {
        id: pcDelegate
        width: pcGrid.cellWidth
        height: pcGrid.cellHeight
        padding: 0
        grid: pcGrid

        property alias pcContextMenu : pcContextMenuLoader.item
        property bool wakeSent: false

        readonly property bool ready: model.online && model.paired
        readonly property string statusText: model.statusUnknown ? qsTr("Connecting") :
                                             !model.online ? qsTr("Offline") :
                                             !model.paired ? qsTr("Not paired") : qsTr("Online")
        readonly property string actionText: model.statusUnknown ? "" :
                                             ready ? qsTr("Show games") :
                                             model.online ? qsTr("Pair") :
                                             model.wakeable ? qsTr("Wake PC") : ""

        Accessible.name: model.name + ", " + statusText

        function wake() {
            computerModel.wakeComputer(index)
            wakeSent = true
            wakeTimer.restart()
        }

        Timer {
            id: wakeTimer
            interval: 30000
            onTriggered: wakeSent = false
        }

        // The card itself shows the focus and hover states
        background: Item {}

        Rectangle {
            id: card
            anchors.fill: parent
            anchors.margins: pcGrid.cardSpacing / 2
            radius: Theme.cardRadius
            color: pcDelegate.hovered ? Qt.lighter(Theme.surface, 1.18) : Theme.surface

            FocusRing {
                visible: pcDelegate.highlighted
            }

            // A small drawing of a monitor
            Item {
                x: 28
                y: 28
                width: 84
                height: 68

                Rectangle {
                    width: 84
                    height: 52
                    radius: 8
                    color: ready ? "#A9C7FF" : model.online ? "#5B6675" : Theme.raised
                }

                Rectangle {
                    x: 34
                    y: 52
                    width: 16
                    height: 10
                    color: "#4A5361"
                }

                Rectangle {
                    x: 24
                    y: 62
                    width: 36
                    height: 6
                    radius: 2
                    color: "#4A5361"
                }

                BusyIndicator {
                    y: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 40
                    height: 40
                    visible: model.statusUnknown
                    running: visible
                }
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 28
                anchors.rightMargin: 28
                y: 116
                spacing: 6

                Label {
                    id: pcNameText
                    width: parent.width
                    text: model.name
                    textFormat: Text.PlainText
                    font.pixelSize: 28
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Row {
                    spacing: 8

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: statusLabel.color
                    }

                    Label {
                        id: statusLabel
                        text: statusText
                        color: ready ? Theme.online : model.online ? Theme.attention : Theme.mutedText
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                }

                Label {
                    width: parent.width
                    text: {
                        if (model.statusUnknown) {
                            return ""
                        }
                        else if (!model.online) {
                            return wakeSent ? qsTr("Wake signal sent. This may take a minute.") :
                                   model.wakeable ? qsTr("Can be woken over the network") : ""
                        }
                        else if (!model.paired) {
                            return qsTr("You'll get a PIN to enter on the PC")
                        }
                        else if (model.runningAppName) {
                            return qsTr("Running: %1").arg(model.runningAppName)
                        }
                        else if (model.lastPlayedAppName) {
                            return qsTr("Last played: %1").arg(model.lastPlayedAppName)
                        }
                        else {
                            return qsTr("Ready to stream")
                        }
                    }
                    textFormat: Text.PlainText
                    color: "#B4BCC8"
                    font.pixelSize: 16
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            // This shows what activating the card does, so it isn't a control of its own
            Rectangle {
                visible: actionText !== ""
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 28
                width: Math.min(actionLabel.implicitWidth + 48, parent.width - 56)
                height: 44
                radius: 22
                color: ready ? Theme.accent : Theme.selected

                Label {
                    id: actionLabel
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 24
                    text: actionText
                    color: ready ? Theme.accentText : Theme.text
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
        }

        // Display a tooltip with the full name if it's truncated
        ToolTip.text: model.name
        ToolTip.delay: 1000
        ToolTip.timeout: 5000
        ToolTip.visible: (hovered || highlighted) && pcNameText.truncated

        Loader {
            id: pcContextMenuLoader
            asynchronous: true
            sourceComponent: NavigableMenu {
                id: pcContextMenu
                initiator: pcContextMenuLoader.parent
                MenuItem {
                    text: qsTr("PC Status: %1").arg(model.online ? qsTr("Online") : qsTr("Offline"))
                    font.bold: true
                    enabled: false
                }
                NavigableMenuItem {
                    text: qsTr("View All Apps")
                    onTriggered: {
                        if (pcGrid.StackView.status !== StackView.Active) {
                            return
                        }

                        var component = Qt.createComponent("AppView.qml")
                        stackView.push(component, {"computerUuid": model.uuid, "objectName": model.name, "showHiddenGames": true})
                    }
                    visible: model.online && model.paired
                }
                NavigableMenuItem {
                    text: qsTr("Wake PC")
                    onTriggered: pcDelegate.wake()
                    visible: !model.online && model.wakeable
                }
                NavigableMenuItem {
                    text: qsTr("Test Network")
                    onTriggered: {
                        computerModel.testConnectionForComputer(index)
                        testConnectionDialog.open()
                    }
                }

                NavigableMenuItem {
                    text: qsTr("Rename PC")
                    onTriggered: {
                        renamePcDialog.pcUuid = model.uuid
                        renamePcDialog.originalName = model.name
                        renamePcDialog.open()
                    }
                }
                NavigableMenuItem {
                    text: qsTr("Delete PC")
                    onTriggered: {
                        deletePcDialog.pcUuid = model.uuid
                        deletePcDialog.pcName = model.name
                        deletePcDialog.open()
                    }
                }
                NavigableMenuItem {
                    text: qsTr("View Details")
                    onTriggered: {
                        showPcDetailsDialog.pcDetails = model.details
                        showPcDetailsDialog.open()
                    }
                }
            }
        }

        onClicked: {
            if (pcGrid.StackView.status !== StackView.Active) {
                return
            }

            if (model.online) {
                if (!model.serverSupported) {
                    errorDialog.text = qsTr("The version of GeForce Experience on %1 is not supported by this build of Moonlight. You must update Moonlight to stream from %1.").arg(model.name)
                    errorDialog.helpText = ""
                    errorDialog.open()
                }
                else if (model.paired) {
                    // go to game view
                    var component = Qt.createComponent("AppView.qml")
                    stackView.push(component, {"computerUuid": model.uuid, "objectName": model.name})
                }
                else if (!pairDialog.pairingInProgress) {
                    var pin = computerModel.generatePinString()

                    // Kick off pairing in the background
                    computerModel.pairComputer(index, pin)

                    // Display the pairing dialog
                    pairDialog.pin = pin
                    pairDialog.open()
                }
            } else if (!model.statusUnknown && model.wakeable) {
                wake()
            } else {
                // Using open() here because it may be activated by keyboard
                pcContextMenu.open()
            }
        }

        onPressAndHold: {
            // popup() ensures the menu appears under the mouse cursor
            if (pcContextMenu.popup) {
                pcContextMenu.popup()
            }
            else {
                // Qt 5.9 doesn't have popup()
                pcContextMenu.open()
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton;
            onClicked: {
                parent.pressAndHold()
            }
        }

        // This must be on top of the MouseArea above
        ToolButton {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: pcGrid.cardSpacing / 2 + 20
            width: 44
            height: 44
            focusPolicy: Qt.NoFocus
            icon.source: "qrc:/res/more.svg"
            icon.color: Theme.text
            onClicked: pcContextMenu.popup(x + width - pcContextMenu.width, y + height + 8)

            Accessible.name: qsTr("More options")

            background: Rectangle {
                radius: 22
                color: parent.hovered ? Theme.selected : Theme.raised
            }
        }

        Keys.onMenuPressed: {
            // We must use open() here so the menu is positioned on
            // the ItemDelegate and not where the mouse cursor is
            pcContextMenu.open()
        }

        Keys.onDeletePressed: {
            deletePcDialog.pcUuid = model.uuid
            deletePcDialog.pcName = model.name
            deletePcDialog.open()
        }
    }

    ErrorMessageDialog {
        id: errorDialog

        // Using Setup-Guide here instead of Troubleshooting because it's likely that users
        // will arrive here by forgetting to enable GameStream or not forwarding ports.
        helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide"
    }

    NavigableMessageDialog {
        id: pairDialog
        closePolicy: Popup.CloseOnEscape

        // don't allow edits to the rest of the window while open
        property string pin : "0000"
        property bool pairingInProgress : false
        text:qsTr("Please enter %1 on your host PC. This dialog will close when pairing is completed.").arg(pin)+"\n\n"+
             qsTr("If your host PC is running Sunshine, navigate to the Sunshine web UI to enter the PIN.")
        standardButtons: Dialog.Cancel
        onAboutToShow: {
            pairingInProgress = true
        }
        onAboutToHide: {
            pairingInProgress = false
        }
        onRejected: {
            // FIXME: We should interrupt pairing here
        }
    }

    NavigableMessageDialog {
        id: deletePcDialog
        // don't allow edits to the rest of the window while open
        property string pcUuid : ""
        property string pcName : ""
        text: qsTr("Are you sure you want to remove '%1'?").arg(pcName)
        standardButtons: Dialog.Yes | Dialog.No

        onAccepted: {
            computerModel.deleteComputer(pcUuid)
        }
    }

    NavigableMessageDialog {
        id: testConnectionDialog
        closePolicy: Popup.CloseOnEscape
        standardButtons: Dialog.Ok

        onAboutToShow: {
            testConnectionDialog.text = qsTr("Moonlight is testing your network connection to determine if any required ports are blocked.") + "\n\n" + qsTr("This may take a few seconds…")
            showSpinner = true
        }

        function connectionTestComplete(result, blockedPorts)
        {
            if (result === -1) {
                text = qsTr("The network test could not be performed because none of Moonlight's connection testing servers were reachable from this PC. Check your Internet connection or try again later.")
                imageSrc = "qrc:/res/baseline-warning-24px.svg"
            }
            else if (result === 0) {
                text = qsTr("This network does not appear to be blocking Moonlight. If you still have trouble connecting, check your PC's firewall settings.") + "\n\n" + qsTr("If you are trying to stream over the Internet, install the Moonlight Internet Hosting Tool on your gaming PC and run the included Internet Streaming Tester to check your gaming PC's Internet connection.")
                imageSrc = "qrc:/res/baseline-check_circle_outline-24px.svg"
            }
            else {
                text = qsTr("Your PC's current network connection seems to be blocking Moonlight. Streaming over the Internet may not work while connected to this network.") + "\n\n" + qsTr("The following network ports were blocked:") + "\n"
                text += blockedPorts
                imageSrc = "qrc:/res/baseline-error_outline-24px.svg"
            }

            // Stop showing the spinner and show the image instead
            showSpinner = false
        }
    }

    NavigableDialog {
        id: renamePcDialog
        property string label: qsTr("Enter the new name for this PC:")
        property string originalName
        property string pcUuid : ""

        standardButtons: Dialog.Ok | Dialog.Cancel

        onOpened: {
            // Force keyboard focus on the textbox so keyboard navigation works
            editText.forceActiveFocus()
        }

        onClosed: {
            editText.clear()
        }

        onAccepted: {
            if (editText.text) {
                computerModel.renameComputer(pcUuid, editText.text)
            }
        }

        ColumnLayout {
            Label {
                text: renamePcDialog.label
                font.bold: true
            }

            TextField {
                id: editText
                placeholderText: renamePcDialog.originalName
                Layout.fillWidth: true
                focus: true

                Keys.onReturnPressed: {
                    renamePcDialog.accept()
                }

                Keys.onEnterPressed: {
                    renamePcDialog.accept()
                }
            }
        }
    }

    NavigableMessageDialog {
        id: showPcDetailsDialog
        property string pcDetails : "";
        text: showPcDetailsDialog.pcDetails
        imageSrc: "qrc:/res/baseline-help_outline-24px.svg"
        standardButtons: Dialog.Ok
    }

    ScrollBar.vertical: ScrollBar {}
}
