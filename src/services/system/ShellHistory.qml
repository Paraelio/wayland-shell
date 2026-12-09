pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    property var shellHistory: []
    property var ownHistory: []
    property bool loaded: false
    property bool _pendingLoad: false

    readonly property var history: ownHistory.concat(shellHistory)
    readonly property string ownPath: Config.paths.stateDir + "/launcher-history.json"

    function load() {
        if (loaded)
            return
        if (!Config.migrationFinished) {
            _pendingLoad = true
            return
        }
        loaded = true
        _pendingLoad = false

        if (storeFile.path.length === 0 && Config.paths.stateDir.length > 0) {
            initProc.command = ["mkdir", "-p", Config.paths.stateDir]
            initProc.running = true
        }

        const histFile = Quickshell.env("HISTFILE")
        if (histFile && histFile.length > 0 && !histProc.running) {
            // Fixed pipeline; the history path is passed as a positional argument.
            histProc.command = ["sh", "-c",
                "sed 's/^: [0-9]*:[0-9]*;//' \"$1\" | grep -v '^ ' | tac | head -n 5000",
                "paraelio-shell-history", histFile]
            histProc.running = true
        }
    }

    property Connections migrationWait: Connections {
        target: Config

        function onMigrationFinishedChanged() {
            if (Config.migrationFinished && root._pendingLoad)
                root.load()
        }
    }

    function record(command) {
        if (!command || command.length === 0)
            return
        const next = ownHistory.filter(c => c !== command)
        next.unshift(command)
        ownHistory = next.slice(0, Config.launcher.maxHistory)
        if (storeFile.path.length > 0)
            storeFile.setText(JSON.stringify(ownHistory))
    }

    function search(query) {
        if (!loaded)
            return []

        const q = (query || "").toLowerCase().trim()
        if (q.length === 0)
            return history.slice(0, 50)

        const results = []
        const seen = new Set()

        for (let i = 0; i < history.length; i++) {
            const cmd = history[i]
            if (cmd.toLowerCase().includes(q) && !seen.has(cmd)) {
                results.push(cmd)
                seen.add(cmd)
                if (results.length >= 50)
                    break
            }
        }
        return results
    }

    property Process initProc: Process {
        running: false
        onExited: (code) => {
            if (code === 0)
                storeFile.path = root.ownPath
        }
    }

    property FileView store: FileView {
        id: storeFile
        path: ""
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text() || "[]")
                root.ownHistory = Array.isArray(data) ? data : []
            } catch (e) {
                root.ownHistory = []
            }
        }
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[history] load failed", FileViewError.toString(error))
        }
    }

    property Process histProc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                root.shellHistory = text.split("\n").filter(l => l.trim().length > 0)
            }
        }
    }
}
