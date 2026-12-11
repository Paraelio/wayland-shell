import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../services"
import "sddm"

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-settings"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: opened

    onOpenedChanged: {
        if (root.opened) {
            SddmService.refresh();
            Qt.callLater(() => content.forceActiveFocus());
        } else {
            SddmService.stopPreview();
        }
    }

    Item {
        id: content

        anchors.fill: parent
        focus: root.opened

        Keys.onEscapePressed: event => {
            root.closeRequested();
            event.accepted = true;
        }

        Keys.onLeftPressed: event => {
            sddmSettings.moveSelection(-1, 0);
            event.accepted = true;
        }

        Keys.onRightPressed: event => {
            sddmSettings.moveSelection(1, 0);
            event.accepted = true;
        }

        Keys.onUpPressed: event => {
            sddmSettings.moveSelection(0, -1);
            event.accepted = true;
        }

        Keys.onDownPressed: event => {
            sddmSettings.moveSelection(0, 1);
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 1080)
            height: Math.min(parent.height - 80, 720)
            radius: 18
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.7
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 8
            }

            MouseArea {
                anchors.fill: parent
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.preferredWidth: 224
                    Layout.fillHeight: true
                    radius: 18
                    color: Theme.alpha(Theme.mantle, 0.65)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: "Configurações"
                            color: Theme.text
                            font.family: Theme.bodyFont
                            font.pixelSize: Theme.fontXl
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Paraelio Shell"
                            color: Theme.alpha(Theme.text, 0.4)
                            font.family: Theme.bodyFont
                            font.pixelSize: 9
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.topMargin: 14
                            Layout.preferredHeight: 38
                            radius: 8
                            color: Theme.alpha(Theme.blue, 0.16)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: Theme.glyphMonitor
                                    color: Theme.blue
                                    font.family: Theme.nerdFont
                                    font.pixelSize: 13
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: "Tela de login"
                                    color: Theme.text
                                    font.family: Theme.bodyFont
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            text: "Tema do greeter do SDDM. Alterações não reiniciam o serviço; o novo tema aparece na próxima tela de login."
                            color: Theme.alpha(Theme.text, 0.35)
                            font.family: Theme.bodyFont
                            font.pixelSize: 9
                            wrapMode: Text.WordWrap
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        Text {
                            Layout.fillWidth: true
                            text: SddmService.helperAvailable ? "Helper privilegiado disponível" : "Helper privilegiado ausente"
                            color: SddmService.helperAvailable ? Theme.alpha(Theme.green, 0.75) : Theme.alpha(Theme.yellow, 0.8)
                            font.family: Theme.bodyFont
                            font.pixelSize: 8
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 1
                    color: Theme.alpha(Theme.text, 0.02)
                    radius: 18

                    SddmSettings {
                        id: sddmSettings

                        anchors.fill: parent
                        anchors.margins: 20
                    }
                }
            }
        }
    }
}
