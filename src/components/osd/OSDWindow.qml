import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import QtQuick.Effects
import "../../services"

PanelWindow {
    id: root

    anchors { bottom: true; left: true; right: true }
    implicitHeight: 84
    margins { bottom: 100 }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    visible: OSD.active || osdRect.opacity > 0.01

    Item {
        anchors.fill: parent

        Rectangle {
            id: osdRect
            anchors.centerIn: parent
            width: 320
            height: 84
            radius: 16
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder
            opacity: OSD.active ? 1 : 0
            scale: OSD.active ? 1.0 : 0.95

            Behavior on opacity { NumberAnimation { duration: 130 } }
            Behavior on scale {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.6
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 4
            }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                Text {
                    Layout.preferredWidth: 32
                    Layout.alignment: Qt.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: OSD.icon
                    color: OSD.muted ? Theme.volMuted : Theme.text
                    font.family: Theme.nerdFont
                    font.pixelSize: 26
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Theme.alpha(Theme.text, 0.12)
                    }

                    Rectangle {
                        width: Math.max(
                            parent.height,
                            parent.width * Math.max(0, Math.min(100, OSD.value)) / 100
                        )
                        height: parent.height
                        radius: height / 2
                        color: OSD.muted ? Theme.volMuted : OSD.accent

                        Behavior on width {
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }

                Text {
                    Layout.preferredWidth: 48
                    Layout.alignment: Qt.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    text: OSD.value >= 0 ? OSD.value + "%" : "--%"
                    color: OSD.muted ? Theme.volMuted : Theme.text
                    font.family: "Noto Sans"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}