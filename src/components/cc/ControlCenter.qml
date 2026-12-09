import "."
import "../../lib/session.js" as Session
import "../../services"
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool opened: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volValue: sinkAudio ? Math.round((sinkAudio.volume || 0) * 100) : 0
    readonly property bool volMuted: sinkAudio ? sinkAudio.muted === true : false
    property int brightValue: 50
    property int brightMax: 0
    property bool brightAvailable: false
    property string backlightDev: ""
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property var btAdapter: {
        const adapters = Bluetooth.adapters ? Bluetooth.adapters.values : [];
        return adapters.length > 0 ? adapters[0] : null;
    }
    readonly property bool btOn: btAdapter ? btAdapter.enabled : false

    signal closeRequested()
    signal wifiPickRequested()
    signal bluetoothPickRequested()
    signal clipboardRequested()
    signal powerMenuRequested()

    function refresh() {
        backlightFind.running = true;
        Audio.refreshAll();
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "paraelio-shell-control-center"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: opened
    onOpenedChanged: {
        Audio.active = opened;
        if (opened) {
            refresh();
            contentRoot.forceActiveFocus();
        }
    }

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    Process {
        id: backlightFind

        running: false
        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]

        stdout: StdioCollector {
            onStreamFinished: {
                const dev = text.trim();
                if (!dev)
                    return ;

                root.backlightDev = dev;
                blMaxFile.path = "/sys/class/backlight/" + dev + "/max_brightness";
                blValueFile.path = "/sys/class/backlight/" + dev + "/brightness";
                root.brightAvailable = true;
            }
        }

    }

    FileView {
        id: blMaxFile

        path: ""
        onTextChanged: {
            const v = parseInt(text().trim());
            if (!isNaN(v) && v > 0)
                root.brightMax = v;

        }
    }

    FileView {
        id: blValueFile

        path: ""
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = parseInt(text().trim());
            if (isNaN(v) || root.brightMax <= 0)
                return ;

            root.brightValue = Math.round(v * 100 / root.brightMax);
        }
    }

    Process {
        id: brightSet

        running: false
        command: []
        onExited: blValueFile.reload()
    }

    Timer {
        id: brightDebounce

        property int pending: 0

        interval: 40
        onTriggered: {
            brightSet.command = ["brightnessctl", "set", pending + "%"];
            brightSet.running = true;
        }
    }

    Item {
        id: contentRoot

        anchors.fill: parent
        focus: root.opened
        Keys.onEscapePressed: (event) => {
            root.closeRequested();
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card

            width: 400
            height: contentColumn.implicitHeight + 32
            radius: 18
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder
            layer.enabled: true

            anchors {
                top: parent.top
                right: parent.right
                topMargin: Theme.barHeight + 4
                rightMargin: 16
            }

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: contentColumn

                spacing: 12

                anchors {
                    fill: parent
                    margins: 16
                }

                Row {
                    width: parent.width
                    height: 64
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    Image {
                        width: 64
                        height: 64
                        fillMode: Image.PreserveAspectFit
                        source: Qt.resolvedUrl("../../../assets/paraelio-logo.png")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: 20
                        font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                        text: "Paraelio Shell"
                    }

                }

                Slider {
                    width: parent.width
                    height: 52
                    icon: root.volMuted ? Theme.glyphVolumeMute : Theme.glyphVolumeHigh
                    label: "Volume"
                    value: root.volValue
                    muted: root.volMuted
                    accent: Theme.lavender
                    onMoved: (v) => {
                        if (root.sinkAudio)
                            root.sinkAudio.volume = v / 100;

                    }
                    onMuteToggled: {
                        if (root.sinkAudio)
                            root.sinkAudio.muted = !root.sinkAudio.muted;

                    }
                }

                SinkDropdown {
                    width: parent.width
                }

                Slider {
                    width: parent.width
                    height: root.brightAvailable ? 52 : 0
                    visible: root.brightAvailable
                    icon: root.brightValue >= 50 ? Theme.glyphSun : Theme.glyphSunLow
                    label: "Brightness"
                    value: root.brightValue
                    accent: Theme.yellow
                    onMoved: (v) => {
                        brightDebounce.pending = v;
                        brightDebounce.restart();
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.pillBorder
                }

                Item {
                    width: parent.width
                    height: 152

                    Column {
                        width: parent.width
                        spacing: 8

                        Row {
                            width: parent.width
                            spacing: 10

                            Toggle {
                                width: (parent.width - 10) / 2
                                height: 72
                                icon: Theme.glyphWifi
                                label: "WiFi"
                                active: root.wifiOn
                                accent: Theme.blue
                                onToggled: Networking.wifiEnabled = !root.wifiOn
                            }

                            Toggle {
                                width: (parent.width - 10) / 2
                                height: 72
                                icon: Theme.glyphBluetooth
                                label: "Bluetooth"
                                active: root.btOn
                                accent: Theme.blue
                                onToggled: {
                                    if (root.btAdapter)
                                        root.btAdapter.enabled = !root.btOn;

                                }
                            }

                        }

                        Row {
                            width: parent.width
                            spacing: 10

                            Toggle {
                                width: (parent.width - 10) / 2
                                height: 72
                                icon: Notifs.dnd ? Theme.glyphBellOff : Theme.glyphBell
                                label: "DND"
                                active: Notifs.dnd
                                accent: Theme.red
                                onToggled: Notifs.toggleDnd()
                            }

                            Toggle {
                                width: (parent.width - 10) / 2
                                height: 72
                                icon: Theme.glyphCoffee
                                label: Audio.idleInhibited ? "Idle off" : "Idle on"
                                active: Audio.idleInhibited
                                accent: Theme.green
                                opacity: Audio.idleRunning ? 1 : 0.4
                                onToggled: Audio.toggleIdle()
                            }

                        }

                    }

                }

                Rectangle {
                    width: parent.width
                    height: Audio.apps.length > 0 ? appCol.implicitHeight + 16 : 0
                    visible: height > 0
                    radius: 10
                    color: Theme.alpha(Theme.text, 0.04)

                    Column {
                        id: appCol

                        spacing: 6

                        anchors {
                            fill: parent
                            margins: 8
                        }

                        Repeater {
                            model: Audio.apps

                            AppVolumeRow {
                                width: appCol.width
                                appData: modelData
                            }

                        }

                    }

                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.pillBorder
                }

                Item {
                    width: parent.width
                    height: 44

                    Row {
                        anchors.fill: parent
                        spacing: 8

                        PickButton {
                            width: (parent.width - 16) / 3
                            height: parent.height
                            icon: Theme.glyphWifi
                            label: "Networks"
                            accent: Theme.blue
                            onClicked: root.wifiPickRequested()
                        }

                        PickButton {
                            width: (parent.width - 16) / 3
                            height: parent.height
                            icon: Theme.glyphBluetooth
                            label: "Devices"
                            accent: Theme.blue
                            onClicked: root.bluetoothPickRequested()
                        }

                        PickButton {
                            width: (parent.width - 16) / 3
                            height: parent.height
                            icon: "\uf0c5"
                            label: "Clipboard"
                            accent: Theme.lavender
                            onClicked: root.clipboardRequested()
                        }

                    }

                }

                // ===== Circular Stats (Disk & RAM) =====
                Item {
                    width: parent.width
                    height: 120

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        spacing: 20

                        CircularStats {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            label: "RAM"
                            percentage: SystemMonitor.ramPercent
                            detail: SystemMonitor.ramText
                            ringColor: Theme.lavender
                        }

                        CircularStats {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignHCenter
                            label: "Disk"
                            percentage: SystemMonitor.diskPercent
                            detail: SystemMonitor.diskText
                            ringColor: Theme.blue
                        }

                    }

                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.pillBorder
                }
                // ===== GitHub Calendar =====

                Item {
                    width: parent.width
                    visible: GitHubService.username.length > 0
                    height: visible ? gitCol.implicitHeight + 16 : 0

                    Column {
                        id: gitCol

                        anchors.centerIn: parent
                        spacing: 12
                        width: parent.width - 32

                        GitHubCalendar {
                            id: gitCalendar

                            width: parent.width
                            anchors.horizontalCenter: parent.horizontalCenter
                        }

                    }

                }

                Rectangle {
                    width: parent.width
                    visible: GitHubService.username.length > 0
                    height: visible ? 1 : 0
                    color: Theme.pillBorder
                }

                Item {
                    width: parent.width
                    height: 48

                    Row {
                        anchors.fill: parent
                        spacing: 10

                        ActionButton {
                            width: (parent.width - 10) / 2
                            height: parent.height
                            icon: Theme.glyphLock
                            label: "Lock"
                            accent: Theme.text
                            onClicked: {
                                Quickshell.execDetached(Session.lockCommand(Capabilities.detected));
                                root.closeRequested();
                            }
                        }

                        ActionButton {
                            width: (parent.width - 10) / 2
                            height: parent.height
                            icon: Theme.glyphPower
                            label: "Power"
                            accent: Theme.red
                            onClicked: {
                                root.powerMenuRequested();
                                root.closeRequested();
                            }
                        }

                    }

                }

            }

            Behavior on height {
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }

            }

            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.7
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 8
            }

        }

    }

}
