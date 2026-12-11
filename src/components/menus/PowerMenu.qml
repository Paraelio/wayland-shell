import "../../lib/session.js" as Session
import "../../services"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool opened: false
    property int focusedIndex: 0
    property bool confirmationMode: false
    property int confirmIndex: 0
    property int pendingAction: -1
    readonly property var actions: [{
        "icon": "\uf023",
        "label": "Lock",
        "color": Theme.blue
    }, {
        "icon": "\uf186",
        "label": "Suspend",
        "color": Theme.yellow
    }, {
        "icon": "\uf021",
        "label": "Reboot",
        "color": Theme.green
    }, {
        "icon": "\uf011",
        "label": "Shutdown",
        "color": Theme.red
    }, {
        "icon": "\uf08b",
        "label": "Logout",
        "color": Theme.lavender
    }, {
        "icon": "\uf00d",
        "label": "Cancelar",
        "color": Theme.overlay0
    }]

    signal closeRequested()

    function executeAction(index) {
        switch (index) {
        case 0:
            Quickshell.execDetached(Session.lockCommand(Capabilities.detected));
            root.closeRequested();
            break;
        case 1:
            Quickshell.execDetached(["systemctl", "suspend"]);
            root.closeRequested();
            break;
        case 2:
            pendingAction = index;
            confirmIndex = 0;
            confirmationMode = true;
            break;
        case 3:
            pendingAction = index;
            confirmIndex = 0;
            confirmationMode = true;
            break;
        case 4:
            Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit");
            root.closeRequested();
            break;
        case 5:
            root.closeRequested();
            break;
        }
    }

    function confirmAction() {
        if (confirmIndex === 1) {
            if (pendingAction === 2)
                Quickshell.execDetached(["systemctl", "reboot"]);

            if (pendingAction === 3)
                Quickshell.execDetached(["systemctl", "poweroff"]);

            root.closeRequested();
        } else {
            confirmationMode = false;
        }
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-powermenu"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: opened
    onOpenedChanged: {
        if (opened) {
            focusedIndex = 0;
            confirmationMode = false;
            contentRoot.forceActiveFocus();
        }
    }

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    Item {
        id: contentRoot

        anchors.fill: parent
        focus: root.opened
        Keys.onEscapePressed: (event) => {
            if (confirmationMode)
                confirmationMode = false;
            else
                root.closeRequested();
            event.accepted = true;
        }
        Keys.onUpPressed: (event) => {
            if (!confirmationMode && focusedIndex >= 3)
                focusedIndex -= 3;

            event.accepted = true;
        }
        Keys.onDownPressed: (event) => {
            if (!confirmationMode && focusedIndex < 3)
                focusedIndex += 3;

            event.accepted = true;
        }
        Keys.onLeftPressed: (event) => {
            if (confirmationMode) {
                if (confirmIndex > 0)
                    confirmIndex--;

            } else {
                if (focusedIndex % 3 !== 0)
                    focusedIndex--;

            }
            event.accepted = true;
        }
        Keys.onRightPressed: (event) => {
            if (confirmationMode) {
                if (confirmIndex < 1)
                    confirmIndex++;

            } else {
                if (focusedIndex % 3 !== 2)
                    focusedIndex++;

            }
            event.accepted = true;
        }
        Keys.onReturnPressed: (event) => {
            if (confirmationMode)
                confirmAction();
            else
                executeAction(focusedIndex);
            event.accepted = true;
        }
        Keys.onEnterPressed: (event) => {
            if (confirmationMode)
                confirmAction();
            else
                executeAction(focusedIndex);
            event.accepted = true;
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha(Theme.base, 0.6)
            visible: root.opened
        }

        GridLayout {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.9, 1100)
            height: Math.min(parent.height * 0.75, 700)
            columns: 3
            rowSpacing: 24
            columnSpacing: 24

            Repeater {
                model: root.actions.length

                Rectangle {
                    required property int index
                    readonly property var modelData: root.actions[index]
                    readonly property bool isFocused: root.focusedIndex === index && !root.confirmationMode

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 32
                    color: isFocused ? modelData.color : Theme.alpha(Theme.pill, 0.85)
                    border.width: 2
                    border.color: isFocused ? "transparent" : Theme.alpha(modelData.color, 0.3)

                    Column {
                        anchors.centerIn: parent
                        spacing: 16

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            color: isFocused ? Theme.base : modelData.color
                            font.family: Theme.nerdFont
                            font.pixelSize: Math.min(root.width, root.height) * 0.1
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: isFocused ? Theme.base : Theme.alpha(Theme.text, 0.8)
                            font.family: "Noto Sans"
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }

                    }

                    HoverHandler {
                        onHoveredChanged: {
                            if (hovered && !root.confirmationMode)
                                root.focusedIndex = index;

                        }
                    }

                    TapHandler {
                        onTapped: {
                            if (!root.confirmationMode) {
                                root.focusedIndex = index;
                                root.executeAction(index);
                            }
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                }

            }

        }

        Rectangle {
            anchors.centerIn: parent
            width: 400
            height: 200
            radius: 24
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder
            visible: root.confirmationMode
            opacity: root.confirmationMode ? 1 : 0
            scale: root.confirmationMode ? 1 : 0.9
            layer.enabled: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Tem certeza?"
                    color: Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: 24
                    font.weight: Font.Bold
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.pendingAction === 2 ? "O sistema será reiniciado." : "O sistema será desligado."
                    color: Theme.alpha(Theme.text, 0.7)
                    font.family: "Noto Sans"
                    font.pixelSize: 14
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    spacing: 16

                    Rectangle {
                        // CORREÇÃO: Declarado isFocused no Rectangle, e o Text usa o ID do parent
                        readonly property bool isFocused: root.confirmIndex === 0

                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 12
                        color: isFocused ? Theme.alpha(Theme.text, 0.15) : "transparent"
                        border.width: isFocused ? 1 : 0
                        border.color: Theme.alpha(Theme.text, 0.4)

                        Text {
                            anchors.centerIn: parent
                            text: "Cancelar"
                            color: Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        TapHandler {
                            onTapped: {
                                root.confirmIndex = 0;
                                root.confirmationMode = false;
                            }
                        }

                    }

                    Rectangle {
                        // CORREÇÃO: Declarado isFocused no Rectangle, e o Text usa o ID do parent
                        readonly property bool isFocused: root.confirmIndex === 1

                        Layout.fillWidth: true
                        Layout.preferredHeight: 44
                        radius: 12
                        color: isFocused ? Theme.red : Theme.alpha(Theme.red, 0.2)
                        border.width: isFocused ? 1 : 0
                        border.color: Theme.red

                        Text {
                            anchors.centerIn: parent
                            text: "Confirmar"
                            // CORREÇÃO: Usando parent.isFocused
                            color: parent.isFocused ? Theme.base : Theme.text
                            font.family: "Noto Sans"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        TapHandler {
                            onTapped: {
                                root.confirmIndex = 1;
                                root.confirmAction();
                            }
                        }

                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }

            }

            Behavior on scale {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }

            }

            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 10
            }

        }

    }

}
