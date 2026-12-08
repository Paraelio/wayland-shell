pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    property var items: []
    property int currentIndex: 0
    property string currentPath: ""
    property string appliedPath: ""
    property bool loading: false

    readonly property string dir: {
        const configured = Config.expandPath(Config.wallpaper.directory)
        if (configured.length > 0)
            return configured
        return Config.paths.picturesDir + "/Wallpapers"
    }

    readonly property string statePath: Config.paths.stateDir + "/wallpaper.json"

    // The picker loads images at their display size, so no thumbnail cache is
    // generated or persisted anymore.
    readonly property bool thumbsReady: true
    readonly property bool thumbsGenerating: false
    readonly property int thumbsTotal: items.length
    readonly property int thumbsDone: items.length

    readonly property int count: items.length

    function at(index) {
        if (items.length === 0) return ""
        const n = items.length
        const i = ((index % n) + n) % n
        return items[i]
    }

    function thumbFor(path) {
        return path
    }

    function next() {
        if (items.length === 0) return
        currentIndex = (currentIndex + 1) % items.length
        currentPath = items[currentIndex]
    }

    function prev() {
        if (items.length === 0) return
        currentIndex = (currentIndex - 1 + items.length) % items.length
        currentPath = items[currentIndex]
    }

    function applyCurrent() {
        if (!currentPath) return
        appliedPath = currentPath
        persist()
        if (Config.wallpaper.applyCommand.length > 0) {
            // The user owns this command; the path is passed as a positional
            // argument instead of being interpolated into the command string.
            applyProc.command = ["sh", "-c",
                Config.wallpaper.applyCommand + " \"$1\"",
                "quickmuse-wallpaper", currentPath]
            applyProc.running = true
        }
    }

    function persist() {
        if (stateFile.path.length > 0)
            stateFile.setText(JSON.stringify({ "path": appliedPath }))
    }

    function prepare() {
        refresh()
    }

    function refresh() {
        if (listProc.running) return
        if (dir.length === 0) {
            items = []
            return
        }
        loading = true
        listProc.running = true
    }

    property Process initProc: Process {
        running: true
        command: ["mkdir", "-p", Config.paths.stateDir]
        onExited: (code) => {
            if (code === 0)
                stateFile.path = root.statePath
        }
    }

    property FileView stateFile: FileView {
        path: ""
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text() || "{}")
                root.appliedPath = data.path || ""
            } catch (e) {
                root.appliedPath = ""
            }
        }
    }

    property Process listProc: Process {
        running: false
        command: dir.length > 0
                 ? ["find", root.dir, "-maxdepth", "1", "-type", "f", "(",
                    "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o",
                    "-iname", "*.png", "-o", "-iname", "*.webp", "-o",
                    "-iname", "*.bmp", ")"]
                 : []
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.length > 0).sort()
                root.items = lines
                if (root.appliedPath) {
                    const idx = lines.indexOf(root.appliedPath)
                    if (idx >= 0) root.currentIndex = idx
                }
                root.currentPath = root.at(root.currentIndex)
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    property Process applyProc: Process {
        running: false
    }
}
