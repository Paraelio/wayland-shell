import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../services"
import "sddm"

FloatingWindow {
    id: root

    property bool opened: false
    signal closeRequested

    readonly property string windowTitle: "paraelio-shell-settings"
    readonly property int shadowMargin: 16

    property bool placementDone: false
    property int placementAttempts: 0

    title: root.windowTitle
    color: "transparent"
    visible: opened
    implicitWidth: 1080 + root.shadowMargin * 2
    implicitHeight: 720 + root.shadowMargin * 2
    minimumSize: Qt.size(820, 560)

    onOpenedChanged: {
        if (root.opened) {
            root.placementDone = false;
            root.placementAttempts = 0;
            SddmService.refresh();
            Hyprland.refreshToplevels();
            Qt.callLater(() => {
                content.forceActiveFocus();
                root.placeWindow();
            });
        } else {
            SddmService.stopPreview();
            root.placementDone = false;
        }
    }

    onClosed: root.closeRequested()

    onBackingWindowVisibleChanged: {
        if (root.backingWindowVisible)
            root.placeWindow();
    }

    function toplevelForWindow() {
        const values = Hyprland.toplevels?.values ?? [];
        for (let i = 0; i < values.length; i++) {
            if (values[i].title === root.windowTitle)
                return values[i];
        }
        return null;
    }

    // FloatingWindow is a regular toplevel, so the compositor tiles it by
    // default. Once the window exists, make it float, size it and center it.
    function placeWindow() {
        if (!root.opened || root.placementDone)
            return;

        const toplevel = root.toplevelForWindow();
        if (toplevel === null)
            return;

        // Quickshell reports Hyprland addresses without the 0x prefix.
        const address = (toplevel.address || "").replace(/^0x/, "");
        const selector = address.length > 0 ? "address:0x" + address : "title:" + root.windowTitle;
        if (Hyprland.usingLua) {
            Hyprland.dispatch("hl.dsp.window.float({ action = \"set\", window = " + JSON.stringify(selector) + " })");
            Hyprland.dispatch("hl.dsp.window.resize({ x = " + root.implicitWidth + ", y = " + root.implicitHeight + ", window = " + JSON.stringify(selector) + " })");
            Hyprland.dispatch("hl.dsp.window.center({ window = " + JSON.stringify(selector) + " })");
        } else {
            const legacySelector = "title:" + root.windowTitle;
            Hyprland.dispatch("setfloating " + legacySelector);
            Hyprland.dispatch("focuswindow " + legacySelector);
            Hyprland.dispatch("resizeactive exact " + root.implicitWidth + " " + root.implicitHeight);
            Hyprland.dispatch("centerwindow");
        }
        root.placementDone = true;
    }

    Connections {
        target: Hyprland.toplevels

        function onValuesChanged() {
            root.placeWindow();
        }
    }

    // The compositor may announce the toplevel a moment after the backing
    // window becomes visible, before its title reaches the Hyprland model.
    Timer {
        interval: 100
        repeat: true
        running: root.opened && !root.placementDone && root.placementAttempts < 30

        onTriggered: {
            root.placementAttempts++;
            root.placeWindow();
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

        Rectangle {
            id: card

            anchors.fill: parent
            anchors.margins: root.shadowMargin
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
