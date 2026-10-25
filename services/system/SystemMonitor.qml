pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property string targetPath: "/" 

    property int ramPercent: 0
    property string ramText: ""

    property int diskPercent: 0
    property string diskText: ""

    function refresh() {
        if (!ramProc.running) ramProc.running = true
        if (!diskProc.running) {
            diskProc.command = ["sh", "-c", "df -B1 --output=used,size,pcent " + root.targetPath + " | tail -1"]
            diskProc.running = true
        }
    }

    property Process ramProc: Process {
        running: false
        command: ["sh", "-c", "free -b | grep Mem"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/)
                if (parts.length >= 7) {
                    const total = parseInt(parts[1])
                    const available = parseInt(parts[6])
                    const used = total - available
                    
                    root.ramPercent = Math.round((used / total) * 100)
                    
                    // Formata em GB
                    const usedG = (used / (1024*1024*1024)).toFixed(1)
                    const totalG = (total / (1024*1024*1024)).toFixed(1)
                    root.ramText = usedG + " / " + totalG + " GB"
                }
            }
        }
    }

    property Process diskProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/)
                if (parts.length >= 3) {
                    const used = parseInt(parts[0])
                    const total = parseInt(parts[1])
                    root.diskPercent = parseInt(parts[2].replace("%", ""))
                    
                    const usedG = (used / (1024*1024*1024)).toFixed(1)
                    const totalG = (total / (1024*1024*1024)).toFixed(1)
                    root.diskText = usedG + " / " + totalG + " GB"
                }
            }
        }
    }
    property Timer timer: Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}