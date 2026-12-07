pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property string username: "caetanoag"
    
    property var days: [] 
    property bool loading: false

    function refresh() {
        if (proc.running) return
        loading = true
        proc.command = ["curl", "-s", "https://github-contributions-api.jogruber.de/v4/" + username + "?y=last"]
        proc.running = true
    }

    property Process proc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    root.days = data.contributions
                } catch (e) {
                    console.warn("[github] Could not parse JSON:", e)
                }
                root.loading = false
            }
        }
    }

    Component.onCompleted: refresh()
    
    property Timer timer: Timer {
        interval: 86400000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}