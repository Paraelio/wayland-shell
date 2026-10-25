import QtQuick
import Quickshell
import Quickshell.Wayland
import QtQuick.Effects
import "../../services"

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-powermenu"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand
                                        : WlrKeyboardFocus.None

    property int focusedIndex: 2   // padrão: suspend (meio), menos acidental

    readonly property var actions: [
        { icon: "🔒", label: "Lock",
          cmd: ["sh", "-c", "hyprlock || loginctl lock-session"] },
        { icon: "🚪", label: "Logout",
          cmd: ["hyprctl", "dispatch", "exit"] },
        { icon: "🌙", label: "Suspend",
          cmd: ["systemctl", "suspend"] },
        { icon: "🔄", label: "Reboot",
          cmd: ["systemctl", "reboot"] },
        { icon: "⏻", label: "Shutdown",
          cmd: ["systemctl", "poweroff"] },
    ]

    function activate(index) {
        if (index < 0 || index >= actions.length) return
        const a = actions[index]
        Quickshell.execDetached(a.cmd)
        root.closeRequested()
    }

    function moveFocus(delta) {
        focusedIndex = ((focusedIndex + delta) % actions.length + actions.length) % actions.length
    }

    onOpenedChanged: {
        if (opened) {
            focusedIndex = 2
            contentRoot.forceActiveFocus()
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened
        opacity: root.opened ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        Keys.onEscapePressed: (event) => {
            root.closeRequested()
            event.accepted = true
        }
        Keys.onLeftPressed: (event) => {
            root.moveFocus(-1)
            event.accepted = true
        }
        Keys.onRightPressed: (event) => {
            root.moveFocus(1)
            event.accepted = true
        }
        Keys.onReturnPressed: (event) => {
            root.activate(root.focusedIndex)
            event.accepted = true
        }
        Keys.onEnterPressed: (event) => {
            root.activate(root.focusedIndex)
            event.accepted = true
        }

        // Backdrop: fecha ao clicar fora do card
        MouseArea {
            anchors.fill: parent
            enabled: root.opened
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card
            anchors {
                top: parent.top
                right: parent.right
                topMargin: Theme.barHeight + 8
                rightMargin: Theme.barEdgeMargin
            }
            width: contentRow.implicitWidth + 32
            height: contentRow.implicitHeight + 32
            radius: Math.round(18 * Theme.barScale)
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder
            scale: root.opened ? 1 : 0.94

            Behavior on scale {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.7
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 8
            }

            // Consome cliques no card para não fechar o popup
            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            Row {
                id: contentRow
                anchors.centerIn: parent
                spacing: Math.round(10 * Theme.barScale)

                Repeater {
                    model: root.actions

                    Rectangle {
                        required property var modelData
                        required property int index

                        readonly property bool isFocused: index === root.focusedIndex
                        readonly property bool isHovered: hover.hovered

                        width: Math.round(68 * Theme.barScale)
                        height: Math.round(68 * Theme.barScale)
                        radius: Math.round(14 * Theme.barScale)
                        color: isFocused
                               ? Theme.alpha(Theme.red, 0.22)
                               : (isHovered
                                  ? Theme.alpha(Theme.red, 0.14)
                                  : Theme.alpha(Theme.text, 0.05))
                        border.width: isFocused ? 1.5 : 0
                        border.color: Theme.red

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.width { NumberAnimation { duration: 120 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: Math.round(4 * Theme.barScale)

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.icon
                                font.pixelSize: Math.round(22 * Theme.barScale)
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.label
                                color: isFocused ? Theme.red : Theme.alpha(Theme.text, 0.75)
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.fontXs
                                font.weight: isFocused ? Font.DemiBold : Font.Normal
                            }
                        }

                        HoverHandler {
                            id: hover
                            onHoveredChanged: {
                                if (hovered && root.opened)
                                    root.focusedIndex = index
                            }
                        }

                        TapHandler {
                            onTapped: root.activate(index)
                        }
                    }
                }
            }
        }
    }
}