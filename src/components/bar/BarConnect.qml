import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import "../../services"

Row {
    id: root
    spacing: Math.round(10 * Theme.barScale)
    signal wifiPickRequested()
    signal bluetoothPickRequested()
    readonly property var wiredDevice: {
        const list = Networking.devices ? Networking.devices.values : []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].type === DeviceType.Wired)
                return list[i]
        }
        return null
    }
    readonly property var connectedWifi: {
        const list = WifiNetworks.networks
        for (let i = 0; i < list.length; i++) {
            if (list[i].inUse)
                return list[i]
        }
        return null
    }
    readonly property string netState: {
        if (wiredDevice && wiredDevice.connected)
            return "eth"
        if (connectedWifi)
            return "wifi"
        return "off"
    }
    readonly property int netSignal: connectedWifi ? connectedWifi.signal : -1
    readonly property string netIp: wiredDevice ? (wiredDevice.address || "") : ""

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
            onClicked: root.wifiPickRequested()
        }
    }

    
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

    readonly property var btAdapter: {
        const adapters = Bluetooth.adapters ? Bluetooth.adapters.values : []
        return adapters.length > 0 ? adapters[0] : null
    }
    readonly property bool btOn: btAdapter ? btAdapter.enabled : false
    readonly property int btDevices: BTDevices.devices.filter(d => d.connected).length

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
                if (mouse.button === Qt.RightButton) {
                    if (root.btAdapter)
                        root.btAdapter.enabled = !root.btAdapter.enabled
                } else {
                    root.bluetoothPickRequested()
                }
            }
        }
    }
}