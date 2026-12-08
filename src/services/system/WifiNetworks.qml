pragma Singleton
import QtQuick
import Quickshell.Networking

QtObject {
    id: root

    property string filter: ""
    readonly property bool loading: false

    readonly property var wifiDevice: {
        const list = Networking.devices ? Networking.devices.values : []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].type === DeviceType.Wifi)
                return list[i]
        }
        return null
    }

    readonly property var networks: {
        if (!wifiDevice)
            return []
        const list = wifiDevice.networks ? wifiDevice.networks.values : []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const n = list[i]
            if (!n)
                continue
            let signal = n.signalStrength || 0
            if (signal <= 1)
                signal = signal * 100
            out.push({
                ssid: n.name,
                signal: Math.round(Math.max(0, Math.min(100, signal))),
                security: n.security === WifiSecurityType.Open
                          ? "OPEN"
                          : WifiSecurityType.toString(n.security),
                inUse: n.connected === true,
                known: n.known === true
            })
        }
        out.sort((a, b) => {
            if (a.inUse !== b.inUse) return a.inUse ? -1 : 1
            return b.signal - a.signal
        })
        return out
    }

    readonly property var savedSsids: networks.filter(n => n.known).map(n => n.ssid)

    readonly property var filtered: {
        const f = (filter || "").toLowerCase()
        if (f.length === 0)
            return networks
        return networks.filter(n => (n.ssid || "").toLowerCase().includes(f))
    }

    function networkByName(ssid) {
        for (let i = 0; i < networks.length; i++) {
            if (networks[i].ssid === ssid)
                return networks[i]
        }
        return null
    }

    function nativeNetwork(ssid) {
        if (!wifiDevice || !wifiDevice.networks)
            return null
        const list = wifiDevice.networks.values
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].name === ssid)
                return list[i]
        }
        return null
    }

    function isSaved(ssid) {
        const n = networkByName(ssid)
        return n ? n.known : false
    }

    function refresh() {
        if (wifiDevice)
            wifiDevice.scannerEnabled = true
    }

    function connect(ssid, password) {
        const n = nativeNetwork(ssid)
        if (!n)
            return
        if (password && password.length > 0)
            n.connectWithPsk(password)
        else
            n.connect()
    }

    function disconnect(ssid) {
        const n = nativeNetwork(ssid)
        if (n)
            n.disconnect()
    }
}
