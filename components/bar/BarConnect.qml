import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../services"

Row {
    id: root
    spacing: Math.round(10 * Theme.barScale)

    property string netState: "unknown"
    property int netSignal: -1
    property string netIp: ""

    Process {
        id: netProc
        running: true
        command: ["sh", "-c", [
            'export LC_ALL=C',
            'wifi_dev=$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: \'$2=="wifi"{print $1; exit}\')',
            'if [ -n "$wifi_dev" ]; then',
            '    st=$(nmcli -t -g GENERAL.STATE device show "$wifi_dev" 2>/dev/null)',
            '    if [ "$st" = "100 (connected)" ]; then',
            '        nmcli -t -f active,ssid,signal dev wifi 2>/dev/null | awk -F: \'$1=="yes"{print "wifi:"$2":"$3; exit}\'',
            '        exit 0',
            '    fi',
            'fi',
            'eth_dev=$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: \'$2=="ethernet"{print $1; exit}\')',
            'if [ -n "$eth_dev" ]; then',
            '    st=$(nmcli -t -g GENERAL.STATE device show "$eth_dev" 2>/dev/null)',
            '    if [ "$st" = "100 (connected)" ]; then',
            '        ip=$(ip -4 addr show "$eth_dev" 2>/dev/null | grep -oP \'(?<=inet\\s)\\d+(\\.\\d+){3}\' | head -1)',
            '        echo "eth:${ip:-noip}"',
            '        exit 0',
            '    fi',
            'fi',
            'echo "off"',
        ].join("\n")]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                if (v.startsWith("wifi:")) {
                    const body = v.substring(5)
                    const lastColon = body.lastIndexOf(":")
                    if (lastColon > 0) {
                        root.netState = "wifi"
                        root.netSignal = parseInt(body.substring(lastColon + 1)) || 0
                        root.netIp = ""
                    } else {
                        root.netState = "off"
                        root.netSignal = -1
                    }
                } else if (v.startsWith("eth:")) {
                    const ip = v.substring(4)
                    root.netState = "eth"
                    root.netSignal = -1
                    root.netIp = (ip && ip !== "noip") ? ip : ""
                } else {
                    root.netState = "off"
                    root.netSignal = -1
                    root.netIp = ""
                }
            }
        }
    }
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: netProc.running = true
    }

    Item {
        width: netRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: netRow
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.glyphWifi
                color: root.netState === "off" ? Theme.red : Theme.netColor
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                id: netLabel
                anchors.verticalCenter: parent.verticalCenter
                text: root.netState === "off" ? "off"
                    : root.netState === "eth" ? (root.netIp || "eth")
                    : root.netState === "wifi" ? root.netSignal + "%"
                    : "--"
                color: root.netState === "off" ? Theme.red
                     : root.netState === "eth" && !root.netIp ? Theme.yellow
                     : Theme.netColor
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["nm-connection-editor"])
        }
    }

    // Bateria: charging/plugged/discharging/critical com blink
    Item {
        id: batItem
        width: batText.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter
        visible: UPower.displayDevice?.isLaptopBattery ?? false

        readonly property var dev: UPower.displayDevice
        readonly property int pct: Math.round((dev?.percentage ?? 0) * 100)
        readonly property bool charging: dev?.state === UPowerDeviceState.Charging
        readonly property bool plugged:  dev?.state === UPowerDeviceState.PendingCharge
                                       || dev?.state === UPowerDeviceState.FullyCharged
        readonly property bool critical: pct <= 15 && !charging && !plugged

        readonly property string glyph: charging || plugged
                                        ? Theme.glyphPlug
                                        : pct >= 60 ? Theme.glyphBatteryFull
                                        : pct >= 20 ? Theme.glyphBatteryQuarter
                                        : Theme.glyphBatteryEmpty

        Row {
            id: batText
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: batItem.glyph
                color: batItem.critical ? Theme.batCritical
                     : batItem.pct <= 30 ? Theme.batWarning
                     : Theme.batColor
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd

                SequentialAnimation on opacity {
                    running: batItem.critical
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 500 }
                    NumberAnimation { to: 1.0; duration: 500 }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: batItem.pct + "%"
                color: batItem.critical ? Theme.batCritical
                     : batItem.pct <= 30 ? Theme.batWarning
                     : Theme.batColor
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }
        }
    }

    property bool btOn: false
    property int btDevices: 0

    Process {
        id: btProc
        running: true
        command: ["sh", "-c",
            "export LC_ALL=C; " +
            "out=$(bluetoothctl show 2>/dev/null); " +
            "powered=$(echo \"$out\" | grep 'Powered:' | awk '{print $2}'); " +
            "count=$(bluetoothctl devices Connected 2>/dev/null | wc -l); " +
            "echo \"$powered $count\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/)
                root.btOn = parts[0] === "yes"
                root.btDevices = parseInt(parts[1]) || 0
            }
        }
    }
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: btProc.running = true
    }

    Item {
        width: btRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: btRow
            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.glyphBluetooth
                color: root.btOn ? Theme.btColor : Theme.btOff
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: !root.btOn ? "off"
                    : root.btDevices > 0 ? root.btDevices
                    : "on"
                color: root.btOn ? Theme.btColor : Theme.btOff
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton)
                    Quickshell.execDetached(["sh", "-c",
                        Quickshell.env("HOME") + "/.config/waybar/scripts/bluetooth-toggle.sh 2>/dev/null || " +
                        "bluetoothctl power toggle"])
                else
                    Quickshell.execDetached(["blueman-manager"])
            }
        }
    }
}