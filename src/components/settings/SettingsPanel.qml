import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"
import "sddm"

FloatingWindow {
    id: root

    property bool opened: false
    signal closeRequested

    readonly property bool externalWindowActive: SddmService.previewRunning || SddmService.busy
    property bool _restoreFullscreen: false

    title: "paraelio-shell-settings"
    color: Theme.pill
    visible: opened
    implicitWidth: 1280
    implicitHeight: 800

    onOpenedChanged: {
        if (root.opened) {
            root._restoreFullscreen = root.externalWindowActive;
            root.fullscreen = !root.externalWindowActive;
            SddmService.refresh();
            Qt.callLater(() => content.forceActiveFocus());
        } else {
            root._restoreFullscreen = false;
            root.fullscreen = false;
            SddmService.stopPreview();
        }
    }

    onClosed: root.closeRequested()

    onExternalWindowActiveChanged: {
        if (!root.opened)
            return;

        // Yield to the fullscreen greeter or the Polkit authentication dialog.
        if (root.externalWindowActive) {
            root._restoreFullscreen = root.fullscreen;
            root.fullscreen = false;
        } else if (root._restoreFullscreen) {
            root._restoreFullscreen = false;
            root.fullscreen = true;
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

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 300
                Layout.fillHeight: true
                color: Theme.alpha(Theme.mantle, 0.65)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 32
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: "Configurações"
                        color: Theme.text
                        font.family: Theme.bodyFont
                        font.pixelSize: Math.round(Theme.fontXl * 1.3)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Paraelio Shell"
                        color: Theme.alpha(Theme.text, 0.4)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontSm
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 24
                        Layout.preferredHeight: 52
                        radius: 12
                        color: Theme.alpha(Theme.blue, 0.16)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            spacing: 12

                            Text {
                                text: Theme.glyphMonitor
                                color: Theme.blue
                                font.family: Theme.nerdFont
                                font.pixelSize: Theme.fontLg
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Tela de login"
                                color: Theme.text
                                font.family: Theme.bodyFont
                                font.pixelSize: Theme.fontMd
                                font.weight: Font.Medium
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 10
                        text: "Tema do greeter do SDDM. Alterações não reiniciam o serviço; o novo tema aparece na próxima tela de login."
                        color: Theme.alpha(Theme.text, 0.4)
                        font.family: Theme.bodyFont
                        font.pixelSize: Theme.fontMd
                        lineHeight: 1.2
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
                        font.pixelSize: Theme.fontSm
                        wrapMode: Text.WordWrap
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.alpha(Theme.text, 0.02)

                SddmSettings {
                    id: sddmSettings

                    anchors.fill: parent
                    anchors.margins: 28
                }
            }
        }
    }
}
