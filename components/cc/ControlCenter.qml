import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick.Effects
import "../../services"
import "."

PanelWindow {
    id: root

    property bool opened: false
    signal closeRequested()

    signal wifiPickRequested()
    signal bluetoothPickRequested()
    signal clipboardRequested()

    anchors { top: true; right: true; bottom: true; left: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickmuse-control-center"
    WlrLayershell.keyboardFocus: opened
                                ? WlrKeyboardFocus.OnDemand
                                : WlrKeyboardFocus.None

    visible: opened

    property int volValue: 0
    property bool volMuted: false
    property int brightValue: 50
    property int brightMax: 0
    property bool brightAvailable: false
    property string backlightDev: ""
    property bool wifiOn: false
    property bool btOn: false

    
    Process {
        id: volRead
        running: false
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!raw) return
                const m = raw.match(/Volume:\s+([\d.]+)/)
                if (!m) return
                root.volValue = Math.round(parseFloat(m[1]) * 100)
                root.volMuted = raw.indexOf("[MUTED]") !== -1
            }
        }
    }
    Process { id: volSet; running: false; command: []; onExited: volRead.running = true }
    Timer {
        id: volDebounce; interval: 40; property int pending: 0
        onTriggered: {
            volSet.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@",
                              (pending / 100).toFixed(2)]
            volSet.running = true
        }
    }
    Process { id: volMuteSet; running: false; command: []; onExited: volRead.running = true }

    
    Process {
        id: backlightFind
        running: false
        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const dev = text.trim()
                if (!dev) return
                root.backlightDev = dev
                blMaxFile.path = "/sys/class/backlight/" + dev + "/max_brightness"
                blValueFile.path = "/sys/class/backlight/" + dev + "/brightness"
                root.brightAvailable = true
            }
        }
    }
    FileView {
        id: blMaxFile
        path: ""
        onTextChanged: {
            const v = parseInt(text().trim())
            if (!isNaN(v) && v > 0) root.brightMax = v
        }
    }
    FileView {
        id: blValueFile
        path: ""; watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = parseInt(text().trim())
            if (isNaN(v) || root.brightMax <= 0) return
            root.brightValue = Math.round(v * 100 / root.brightMax)
        }
    }
    Process { id: brightSet; running: false; command: []; onExited: blValueFile.reload() }
    Timer {
        id: brightDebounce; interval: 40; property int pending: 0
        onTriggered: {
            brightSet.command = ["brightnessctl", "set", pending + "%"]
            brightSet.running = true
        }
    }

    
    Process {
        id: wifiRead; running: false
        command: ["sh", "-c", "nmcli -t -f WIFI g 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.wifiOn = text.trim() === "enabled" }
    }
    Process { id: wifiSet; running: false; command: []; onExited: wifiRead.running = true }

    
    Process {
        id: btRead; running: false
        command: ["sh", "-c",
            "export LC_ALL=C; bluetoothctl show 2>/dev/null | grep -oP '(?<=Powered: )(yes|no)'"]
        stdout: StdioCollector { onStreamFinished: root.btOn = text.trim() === "yes" }
    }
    Process { id: btSet; running: false; command: []; onExited: btRead.running = true }

    function refresh() {
        volRead.running = true
        backlightFind.running = true
        wifiRead.running = true
        btRead.running = true
        Audio.refreshAll()
    }

    onOpenedChanged: {
        Audio.active = opened
        if (opened) {
            refresh()
            contentRoot.forceActiveFocus()
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        focus: root.opened

        Keys.onEscapePressed: (event) => {
            root.closeRequested(); event.accepted = true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }

        Rectangle {
            id: card
            anchors {
                top: parent.top
                right: parent.right
                topMargin: Theme.barHeight + 4
                rightMargin: 16
            }
            width: 400
            height: contentColumn.implicitHeight + 32
            radius: 18
            color: Theme.pill
            border.width: 1
            border.color: Theme.pillBorder

            Behavior on height {
                NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.7
                shadowColor: Qt.rgba(0, 0, 0, 0.6)
                shadowVerticalOffset: 8
            }

            MouseArea { anchors.fill: parent }

            Column {
                id: contentColumn
                anchors { fill: parent; margins: 16 }
                spacing: 12


                
                Slider {
                    width: parent.width; height: 52
                    icon: root.volMuted ? Theme.glyphVolumeMute : Theme.glyphVolumeHigh
                    label: "Volume"
                    value: root.volValue
                    muted: root.volMuted
                    accent: Theme.lavender
                    onMoved: (v) => { volDebounce.pending = v; volDebounce.restart() }
                    onMuteToggled: {
                        volMuteSet.command = ["wpctl", "set-mute",
                                              "@DEFAULT_AUDIO_SINK@", "toggle"]
                        volMuteSet.running = true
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
                    onMoved: (v) => { brightDebounce.pending = v; brightDebounce.restart() }
                }

                Rectangle {
                    width: parent.width; height: 1; color: Theme.pillBorder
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
                                onToggled: {
                                    wifiSet.command = ["nmcli", "radio", "wifi",
                                                       root.wifiOn ? "off" : "on"]
                                    wifiSet.running = true
                                }
                            }
                            Toggle {
                                width: (parent.width - 10) / 2
                                height: 72
                                icon: Theme.glyphBluetooth
                                label: "Bluetooth"
                                active: root.btOn
                                accent: Theme.blue
                                onToggled: {
                                    btSet.command = ["bluetoothctl", "power",
                                                     root.btOn ? "off" : "on"]
                                    btSet.running = true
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
                    height: Audio.apps.length > 0
                            ? appCol.implicitHeight + 16
                            : 0
                    visible: height > 0
                    radius: 10
                    color: Theme.alpha(Theme.text, 0.04)

                    Column {
                        id: appCol
                        anchors { fill: parent; margins: 8 }
                        spacing: 6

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
                    width: parent.width; height: 1; color: Theme.pillBorder
                }

                
                Item {
                    width: parent.width; height: 44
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
                    height: gitCol.implicitHeight + 16
                    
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
                    height: 1
                    color: Theme.pillBorder
                }
                Item {
                    width: parent.width; height: 48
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
                                Quickshell.execDetached(["sh", "-c",
                                    "hyprlock || loginctl lock-session"])
                                root.closeRequested()
                            }
                        }
                        ActionButton {
                            width: (parent.width - 10) / 2
                            height: parent.height
                            icon: Theme.glyphPower
                            label: "Power"
                            accent: Theme.red
                            onClicked: {
                                Quickshell.execDetached(["sh", "-c",
                                    Quickshell.env("HOME") + "/.config/waybar/scripts/powermenu.sh"])
                                root.closeRequested()
                            }
                        }
                    }
                }
            }
        }
    }
}