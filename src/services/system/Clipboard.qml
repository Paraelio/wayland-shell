pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    property var entries: []
    property bool loading: false
    property string filter: ""

    readonly property bool available: Capabilities.clipboardAvailable
    readonly property string clipboardDir: Config.paths.runtimeDir + "/clipboard"
    property var decodeJobs: []

    readonly property var filtered: {
        const f = (filter || "").toLowerCase()
        if (f.length === 0) return entries
        return entries.filter(e => (e.preview || "").toLowerCase().includes(f))
    }

    function refresh() {
        if (!available || listProc.running) return
        loading = true
        listProc.running = true
    }

    function copyEntry(id) {
        if (!available) return
        copyProc.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy",
            "quickmuse-clipboard", String(id)]
        copyProc.running = true
    }

    function deleteEntry(id) {
        if (!available) return
        deleteProc.command = ["cliphist", "delete", String(id)]
        deleteProc.running = true
    }

    function clearAll() {
        if (!available) return
        wipeProc.command = ["cliphist", "wipe"]
        wipeProc.running = true
    }

    function finishDecode(job) {
        root.decodeJobs = root.decodeJobs.filter(j => j !== job)
        if (job)
            job.destroy()
    }

    function startDecode(id) {
        const job = Qt.createQmlObject(`
            import Quickshell.Io
            Process {
                running: true
                command: ["sh", "-c", "cliphist decode \\"$1\\" > \\"$2/$1.png\\" 2>/dev/null",
                    "quickmuse-clipboard", String(${id}), "${root.clipboardDir}"]
            }
        `, root)
        root.decodeJobs = root.decodeJobs.concat([job])
        job.exited.connect(() => root.finishDecode(job))
    }

    Component.onDestruction: {
        for (let i = 0; i < decodeJobs.length; i++)
            if (decodeJobs[i]) decodeJobs[i].destroy()
        decodeJobs = []
    }

    property Process listProc: Process {
        running: false
        command: ["sh", "-c", "mkdir -p -- \"$1\" && cliphist list",
            "quickmuse-clipboard", root.clipboardDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const out = []
                let decodeCount = 0

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i]
                    if (!line) continue
                    const tab = line.indexOf("\t")
                    if (tab < 0) continue
                    const id = parseInt(line.substring(0, tab))
                    if (isNaN(id)) continue
                    const raw = line.substring(tab + 1)
                    const isImage = raw.startsWith("[[ binary data")
                    
                    const previewPath = isImage
                        ? root.clipboardDir + "/" + id + ".png"
                        : ""

                    out.push({
                        id: id,
                        preview: isImage ? "Imagem" : raw,
                        isImage: isImage,
                        previewPath: previewPath
                    })
                    if (isImage && decodeCount < 15) {
                        decodeCount++
                        root.startDecode(id)
                    }
                }
                root.entries = out
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    property Process copyProc: Process { running: false; onExited: refresh() }
    property Process deleteProc: Process { running: false; onExited: refresh() }
    property Process wipeProc: Process { running: false; onExited: refresh() }
}