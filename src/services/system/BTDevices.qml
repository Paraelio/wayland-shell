pragma Singleton
import QtQuick
import Quickshell.Bluetooth

QtObject {
    id: root

    property string filter: ""

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool scanning: adapter ? adapter.discovering : false
    readonly property bool loading: false

    readonly property var devices: {
        const out = []
        const list = adapter && adapter.devices ? adapter.devices.values : []
        for (let i = 0; i < list.length; i++) {
            const d = list[i]
            if (!d)
                continue
            out.push({
                mac: d.address,
                name: d.name || "",
                alias: d.deviceName || d.name || "",
                connected: d.connected === true,
                paired: d.paired === true,
                trusted: d.trusted === true,
                icon: d.icon || "",
                battery: d.batteryAvailable ? Math.round(d.battery * 100) : -1
            })
        }
        out.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            const na = (a.alias || a.name || "").toLowerCase()
            const nb = (b.alias || b.name || "").toLowerCase()
            return na.localeCompare(nb)
        })
        return out
    }

    readonly property var filtered: {
        const f = (filter || "").toLowerCase()
        if (f.length === 0)
            return devices
        return devices.filter(d =>
            (d.name || "").toLowerCase().includes(f)
            || (d.alias || "").toLowerCase().includes(f)
            || (d.mac || "").toLowerCase().includes(f)
        )
    }

    function deviceByMac(mac) {
        const list = adapter && adapter.devices ? adapter.devices.values : []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].address === mac)
                return list[i]
        }
        return null
    }

    // Models are reactive; these entry points keep the picker API stable.
    function refresh() {}

    function connect(mac) {
        const d = deviceByMac(mac)
        if (d) d.connect()
    }

    function disconnect(mac) {
        const d = deviceByMac(mac)
        if (d) d.disconnect()
    }

    function pair(mac) {
        const d = deviceByMac(mac)
        if (d) {
            d.trusted = true
            d.pair()
        }
    }

    function toggleScan() {
        if (!adapter)
            return
        adapter.discovering = !adapter.discovering
    }
}
