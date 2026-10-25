pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var devices: []
    property bool loading: false
    property bool scanning: false
    property string filter: ""

    readonly property var filtered: {
        const f = (filter || "").toLowerCase()
        if (f.length === 0) return devices
        return devices.filter(d =>
            (d.name || "").toLowerCase().includes(f)
            || (d.alias || "").toLowerCase().includes(f)
            || (d.mac || "").toLowerCase().includes(f)
        )
    }

    function refresh() {
        if (devicesProc.running) return
        loading = true
        devicesProc.running = true
    }

    function connect(mac) {
        actionProc.command = ["bluetoothctl", "connect", mac]
        actionProc.running = true
    }

    function disconnect(mac) {
        actionProc.command = ["bluetoothctl", "disconnect", mac]
        actionProc.running = true
    }

    function pair(mac) {
        actionProc.command = ["sh", "-c",
            "bluetoothctl pair " + mac + " && bluetoothctl trust " + mac]
        actionProc.running = true
    }

    function toggleScan() {
        if (scanning) {
            scanStop()
        } else {
            startScan()
        }
    }

    function startScan() {
        if (scanProc.running) return
        scanning = true
        scanProc.running = true
        scanPollTimer.start()
    }

    function scanStop() {
        if (scanStopProc.running) return
        scanStopProc.command = ["bluetoothctl", "scan", "off"]
        scanStopProc.running = true
        scanning = false
        scanPollTimer.stop()
        refresh()
    }

    
    
    
    property Process devicesProc: Process {
        running: false
        command: ["sh", "-c", [
            'export LC_ALL=C',
            'bluetoothctl devices 2>/dev/null | while read -r line; do',
            '    mac=$(echo "$line" | awk \'{print $2}\')',
            '    [ -z "$mac" ] && continue',
            '    info=$(bluetoothctl info "$mac" 2>/dev/null)',
            '    name=$(echo "$info" | awk -F\': \' \'/^\\s+Name:/{print $2; exit}\')',
            '    alias=$(echo "$info" | awk -F\': \' \'/^\\s+Alias:/{print $2; exit}\')',
            '    connected=$(echo "$info" | awk -F\': \' \'/^\\s+Connected:/{print $2; exit}\')',
            '    paired=$(echo "$info" | awk -F\': \' \'/^\\s+Paired:/{print $2; exit}\')',
            '    trusted=$(echo "$info" | awk -F\': \' \'/^\\s+Trusted:/{print $2; exit}\')',
            '    icon=$(echo "$info" | awk -F\': \' \'/^\\s+Icon:/{print $2; exit}\')',
            '    echo "$mac|$name|$alias|$connected|$paired|$trusted|$icon"',
            'done'
        ].join("\n")]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                const lines = text.split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (!line) continue
                    const parts = line.split("|")
                    if (parts.length < 7) continue
                    out.push({
                        mac: parts[0],
                        name: parts[1],
                        alias: parts[2],
                        connected: parts[3] === "yes",
                        paired: parts[4] === "yes",
                        trusted: parts[5] === "yes",
                        icon: parts[6]
                    })
                }
                out.sort((a, b) => {
                    if (a.connected !== b.connected) return a.connected ? -1 : 1
                    const na = (a.alias || a.name || "").toLowerCase()
                    const nb = (b.alias || b.name || "").toLowerCase()
                    return na.localeCompare(nb)
                })
                root.devices = out
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    
    property Process scanProc: Process {
        running: false
        
        
        command: ["timeout", "30", "bluetoothctl", "scan", "on"]
        stdout: SplitParser {
            onRead: (line) => {
                
                if (line.indexOf("[NEW] Device") >= 0) {
                    
                    if (!devicesProc.running) {
                        devicesProc.running = true
                    }
                }
            }
        }
        onExited: {
            if (root.scanning) {
                
                root.scanning = false
                scanPollTimer.stop()
                root.refresh()
            }
        }
    }

    property Process scanStopProc: Process {
        running: false
        
        onExited: root.refresh()
    }

    
    property Timer scanPollTimer: Timer {
        interval: 2000
        repeat: true
        onTriggered: {
            if (root.scanning && !devicesProc.running)
                devicesProc.running = true
        }
    }

    
    property Process actionProc: Process {
        running: false
        onExited: actionTimer.restart()
    }

    property Timer actionTimer: Timer {
        interval: 600
        onTriggered: refresh()
    }
}