import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick.Effects
import "../../services"

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-contextmenu"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    visible: opened

    property int focusedIndex: 0
    readonly property int columns: 3 

    readonly property var actions: [
        { label: "Launcher",      icon: "󰀻", color: Theme.blue,     cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "launcher", "open"] },
        { label: "Control",       icon: "󰒓", color: Theme.lavender, cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "controlcenter", "open"] },
        { label: "Notifications", icon: "󰂚", color: Theme.yellow,   cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "notifications", "open"] },
        { label: "Wi-Fi",         icon: "󰤨", color: Theme.blue,     cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "wifipicker", "open"] },
        { label: "Bluetooth",     icon: "󰂯", color: Theme.blue,     cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "btpicker", "open"] },
        { label: "Wallpaper",     icon: "󰸉", color: Theme.green,    cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "wallpaper", "open"] },
        { label: "Clipboard",     icon: "󰅍", color: Theme.peach,    cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "clipboard", "open"] },
        { label: "API Hub",       icon: "󰅩", color: Theme.sky,      cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "apihub", "open"] },
        { label: "Power",         icon: "󰐥", color: Theme.red,      cmd: ["quickshell", "-c", "paraelio-shell", "ipc", "call", "powermenu", "open"] }
    ]

    onOpenedChanged: {
        if (opened) {
            focusedIndex = 0
            contentRoot.forceActiveFocus()
        }
    }

    function executeAction(index) {
        if (index < 0 || index >= actions.length) return
        const cmd = actions[index].cmd
        root.closeRequested()
        Quickshell.execDetached(cmd)
    }

    function moveFocus(dx, dy) {
        let newIndex = focusedIndex
        const row = Math.floor(focusedIndex / columns)
        const col = focusedIndex % columns

        if (dx !== 0) {
            let newCol = col + dx
            if (newCol < 0) newCol = 0
            if (newCol >= columns) newCol = columns - 1
            newIndex = row * columns + newCol
        }

        if (dy !== 0) {
            let newRow = row + dy
            if (newRow < 0) newRow = 0
            const maxRow = Math.floor((actions.length - 1) / columns)
            if (newRow > maxRow) newRow = maxRow
            newIndex = newRow * columns + col
        }

        
        if (newIndex >= actions.length) {
            newIndex = actions.length - 1
        }

        if (newIndex >= 0 && newIndex < actions.length) {
            focusedIndex = newIndex
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened

        
        Rectangle {
            anchors.fill: parent
            color: Theme.alpha(Theme.base, 0.6)
            visible: root.opened
        }

        
        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Keys.onEscapePressed: (event) => {
            root.closeRequested()
            event.accepted = true
        }

        Keys.onUpPressed: (event) => { root.moveFocus(0, -1); event.accepted = true }
        Keys.onDownPressed: (event) => { root.moveFocus(0, 1); event.accepted = true }
        Keys.onLeftPressed: (event) => { root.moveFocus(-1, 0); event.accepted = true }
        Keys.onRightPressed: (event) => { root.moveFocus(1, 0); event.accepted = true }
        
        Keys.onReturnPressed: (event) => { root.executeAction(root.focusedIndex); event.accepted = true }
        Keys.onEnterPressed: (event) => { root.executeAction(root.focusedIndex); event.accepted = true }

        
        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.7, 800)
            height: Math.min(parent.height * 0.7, 600)
            radius: 24
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0,0,0,0.7)
                shadowVerticalOffset: 12
            }

            
            MouseArea {
                anchors.fill: parent
            }

            GridLayout {
                anchors.fill: parent
                anchors.margins: 24
                columns: root.columns
                rowSpacing: 16
                columnSpacing: 16

                Repeater {
                    model: root.actions

                    Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isFocused: index === root.focusedIndex

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 20
                        
                        
                        color: isFocused ? modelData.color : Theme.alpha(Theme.text, 0.05)
                        border.width: isFocused ? 0 : 1
                        border.color: Theme.alpha(modelData.color, 0.3)

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 12

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.icon
                                color: isFocused ? Theme.base : modelData.color
                                font.family: Theme.nerdFont
                                font.pixelSize: 36
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                color: isFocused ? Theme.base : Theme.text
                                font.family: "Noto Sans"
                                font.pixelSize: 14
                                font.weight: isFocused ? Font.DemiBold : Font.Medium
                            }
                        }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered) root.focusedIndex = index
                            }
                        }

                        TapHandler {
                            onTapped: {
                                root.focusedIndex = index
                                root.executeAction(index)
                            }
                        }
                    }
                }
            }
        }
    }
}