pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    
    property bool active: false

    property var sinks: []
    property string defaultSinkName: ""
    property var apps: []

    property bool idleRunning: false
    property bool idleInhibited: false

    
    function refreshSinks() {
        if (!sinksProc.running) sinksProc.running = true
        if (!defaultSinkProc.running) defaultSinkProc.running = true
    }

    property Process sinksProc: Process {
        running: false
        command: ["pactl", "-f", "json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text || "[]")
                    const out = []
                    for (let i = 0; i < data.length; i++) {
                        const s = data[i]
                        out.push({
                            index: s.index,
                            name: s.name,
                            description: s.description || s.name,
                            state: s.state || ""
                        })
                    }
                    root.sinks = out
                } catch (e) {
                    console.warn("[audio] sinks parse failed:", e)
                }
            }
        }
    }

    property Process defaultSinkProc: Process {
        running: false
        command: ["pactl", "get-default-sink"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim()
                if (n.length > 0) root.defaultSinkName = n
            }
        }
    }

    function setDefaultSink(name) {
        setDefaultSinkProc.command = ["pactl", "set-default-sink", name]
        setDefaultSinkProc.running = true
    }

    property Process setDefaultSinkProc: Process {
        running: false
        onExited: {
            if (!defaultSinkProc.running) defaultSinkProc.running = true
        }
    }

    
    function refreshApps() {
        if (!appsProc.running) appsProc.running = true
    }

    property Process appsProc: Process {
        running: false
        command: ["pactl", "-f", "json", "list", "sink-inputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text || "[]")
                    const out = []
                    for (let i = 0; i < data.length; i++) {
                        const s = data[i]
                        const props = s.properties || {}
                        const name = props["application.name"]
                                  || props["media.name"]
                                  || props["application.process.binary"]
                                  || ("App " + s.index)

                        
                        const volAny = s.volume || {}
                        const volKey = Object.keys(volAny)[0]
                        const volValue = volKey ? (volAny[volKey].value || 0) : 0
                        const volumePercent = Math.round(volValue / 65536 * 100)

                        out.push({
                            index: s.index,
                            name: name,
                            volume: volumePercent,
                            muted: s.mute === true
                        })
                    }
                    out.sort((a, b) => a.name.localeCompare(b.name))
                    root.apps = out
                } catch (e) {
                    console.warn("[audio] apps parse failed:", e)
                }
            }
        }
    }

    function setAppVolume(index, percent) {
        setAppVolProc.command = ["pactl", "set-sink-input-volume",
                                  String(index), percent + "%"]
        setAppVolProc.running = true
    }

    property Process setAppVolProc: Process { running: false }

    function toggleAppMute(index) {
        setAppMuteProc.command = ["pactl", "set-sink-input-mute",
                                   String(index), "toggle"]
        setAppMuteProc.running = true
    }

    property Process setAppMuteProc: Process {
        running: false
        onExited: refreshApps()
    }

    
    function refreshIdle() {
        if (!idleCheckProc.running) idleCheckProc.running = true
    }

    property Process idleCheckProc: Process {
        running: false
        command: ["sh", "-c",
            "pid=$(pgrep -x hypridle 2>/dev/null | head -1); " +
            "if [ -z \"$pid\" ]; then echo absent; " +
            "else " +
            "  stat=$(ps -o stat= -p $pid 2>/dev/null | tr -d ' '); " +
            "  case \"$stat\" in *T*) echo paused ;; *) echo active ;; esac; " +
            "fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim()
                root.idleRunning = (v === "active" || v === "paused")
                root.idleInhibited = (v === "paused")
            }
        }
    }

    function toggleIdle() {
        if (!root.idleRunning) return
        if (root.idleInhibited)
            idleActionProc.command = ["sh", "-c", "pkill -CONT -x hypridle"]
        else
            idleActionProc.command = ["sh", "-c", "pkill -STOP -x hypridle"]
        idleActionProc.running = true
    }

    property Process idleActionProc: Process {
        running: false
        onExited: idleCheckTimer.restart()
    }

    property Timer idleCheckTimer: Timer {
        interval: 300
        onTriggered: refreshIdle()
    }

    
    function refreshAll() {
        refreshSinks()
        refreshApps()
        refreshIdle()
    }

    property Timer pollTimer: Timer {
        interval: 1000
        running: root.active
        repeat: true
        onTriggered: root.refreshAll()
    }
}