pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../lib/search.js" as SearchLib

QtObject {
    id: root

    property var results: []
    property bool searching: false

    function search(query) {
        if (searchProc.running)
            searchProc.running = false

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
            search(query.substring(7))
            return
        }

        if (dir === "") dir = Quickshell.env("HOME")
        if (dir === "") dir = "/"

        // Explicit argv: user input never reaches a shell.
        searchProc.command = SearchLib.buildFindArgs(dir, term, 3)
        searching = true
        searchProc.running = true
    }

    property Process searchProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.results = SearchLib.parseFindOutput(text, 40)
                root.searching = false
            }
        }
        onExited: root.searching = false
    }
}
