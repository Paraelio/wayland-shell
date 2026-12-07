pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var networks: []
    property var savedSsids: []
    property bool loading: false
    property string filter: ""

    readonly property var filtered: {
        const f = (filter || "").toLowerCase()
        if (f.length === 0) return networks
        return networks.filter(n => (n.ssid || "").toLowerCase().includes(f))
    }

    function isSaved(ssid) {
        return savedSsids.indexOf(ssid) >= 0
    }

    function refresh() {
        if (listProc.running) return
        loading = true
        listProc.running = true
        refreshSaved()
    }

    function refreshSaved() {
        if (savedProc.running) return
        savedProc.running = true
    }

    function connect(ssid, password) {
        if (password && password.length > 0) {
            connectProc.command = ["nmcli", "device", "wifi", "connect",
                                    ssid, "password", password]
        } else {
            
            connectProc.command = ["sh", "-c",
                "nmcli connection up id \"$1\" 2>/dev/null || "
                + "nmcli device wifi connect \"$1\"",
                "_", ssid]
        }
        connectProc.running = true
    }

    function disconnect(ssid) {
        disconnectProc.command = ["sh", "-c",
            "nmcli connection down id \"$1\" 2>/dev/null", "_", ssid]
        disconnectProc.running = true
    }

    property Process listProc: Process {
        running: false
        command: ["sh", "-c",
            "export LC_ALL=C; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const map = {}
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const inUseMatch = line.match(/^([* ]):/)
                    if (!inUseMatch) continue
                    const inUse = inUseMatch[1] === "*"
                    const rest = line.substring(2)
                    const lastColon = rest.lastIndexOf(":")
                    if (lastColon < 0) continue
                    const beforeSecurity = rest.substring(0, lastColon)
                    const security = rest.substring(lastColon + 1)
                    const secondLastColon = beforeSecurity.lastIndexOf(":")
                    if (secondLastColon < 0) continue
                    const ssid = beforeSecurity.substring(0, secondLastColon)
                    const signal = parseInt(beforeSecurity.substring(secondLastColon + 1))
                    if (!ssid || isNaN(signal)) continue

                    const existing = map[ssid]
                    if (!existing || signal > existing.signal) {
                        map[ssid] = {
                            ssid: ssid,
                            signal: signal,
                            security: security || "OPEN",
                            inUse: inUse
                        }
                    } else if (inUse && !existing.inUse) {
                        existing.inUse = true
                    }
                }
                const out = Object.values(map)
                out.sort((a, b) => {
                    if (a.inUse !== b.inUse) return a.inUse ? -1 : 1
                    return b.signal - a.signal
                })
                root.networks = out
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    property Process savedProc: Process {
        running: false
        command: ["sh", "-c",
            "export LC_ALL=C; nmcli -t -f NAME connection show 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.savedSsids = text.split("\n").filter(l => l.length > 0)
            }
        }
    }

    property Process connectProc: Process {
        running: false
        onExited: actionTimer.restart()
    }

    property Process disconnectProc: Process {
        running: false
        onExited: actionTimer.restart()
    }

    property Timer actionTimer: Timer {
        interval: 1500
        onTriggered: refresh()
    }
}