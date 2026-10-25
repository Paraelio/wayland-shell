pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var results: []
    property bool searching: false

    function search(query) {
        if (searchProc.running) {
            searchProc.running = false
        }

        let dir = ""
        let term = ""

        if (query.startsWith("~/")) {
            const parts = query.substring(2).split("/")
            term = parts.pop()
            dir = Quickshell.env("HOME") + "/" + parts.join("/")
        } else if (query.startsWith("/")) {
            const parts = query.split("/")
            term = parts.pop()
            dir = parts.join("/") || "/"
        } else if (query.startsWith("file://")) {
            
            const realPath = query.substring(7)
            search(realPath)
            return
        }

        if (dir === "") dir = Quickshell.env("HOME")
        if (dir === "") dir = "/"
        searchProc.command = ["sh", "-c", 
            "fd --color=never --max-results 40 --absolute-path '" + term + "' '" + dir + "' 2>/dev/null"]
        searching = true
        searchProc.running = true
    }

    property Process searchProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.length > 0)
                const out = []
                for (let i = 0; i < lines.length; i++) {
                    out.push({
                        path: lines[i],
                        name: lines[i].split("/").pop() || lines[i],
                        isFile: true
                    })
                }
                root.results = out
                root.searching = false
            }
        }
        onExited: searching = false
    }
}