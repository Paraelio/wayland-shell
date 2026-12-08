pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../services"

QtObject {
    id: root

    property bool popupOpen: false
    property bool isRecording: false
    property bool isScreenshotMode: true
    property string tempImagePath: "" // Começa vazio e é preenchido pelo script
    
    property string geometry: ""
    property var captureDate: new Date()
    
    property bool micEnabled: false
    property bool sysAudioEnabled: false
    property bool mouseEnabled: false
    property string recordPath: ""
    property int recordTime: 0

    readonly property string defaultMic:
        Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.name : ""
    readonly property string defaultMonitor:
        Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name + ".monitor" : ""

    readonly property string runtimeDir: Config.paths.runtimeDir
    readonly property string imagePathFile: runtimeDir.length > 0 ? runtimeDir + "/image_path" : ""
    readonly property string geometryFile: runtimeDir.length > 0 ? runtimeDir + "/geometry" : ""
    readonly property bool screenshotAvailable: Capabilities.screenshotAvailable
    readonly property bool recordingAvailable: Capabilities.recordingAvailable

    // Native region selection (no grim/slurp). The selector saves the frame to
    // selectionPath and reports the geometry in global coordinates.
    property bool selecting: false
    property string selectionMode: "screenshot"
    // Native frames and the legacy handshake files are short-lived. Keep them
    // in the private runtime dir, or in the cache dir if it is unavailable.
    readonly property string selectionDir:
        runtimeDir.length > 0 ? runtimeDir : Config.paths.cacheDir
    readonly property string selectionPath:
        selectionDir + (selectionMode === "record" ? "/native-preview.png" : "/native-capture.png")

    function beginSelection(mode): void {
        if (mode === "record" && !recordingAvailable) {
            Notifs.notify("Recording unavailable", "Install wf-recorder to record the screen.", "media-record")
            return
        }
        popupOpen = false
        selectionMode = mode
        isScreenshotMode = mode !== "record"
        isRecording = false
        recordTimer.stop()
        if (mode === "record") {
            const now = new Date()
            captureDate = now
            recordPath = Config.paths.videosDir + "/quickmuse-"
                + Qt.formatDateTime(now, "yyyy-MM-dd_HH-mm-ss") + ".mp4"
        }
        selecting = true
    }

    function completeSelection(path, geometryText): void {
        selecting = false
        tempImagePath = path
        geometry = geometryText
        captureDate = new Date()
        popupOpen = true
    }

    function cancelSelection(): void {
        selecting = false
    }

    function ensureOutputDirs(): void {
        const dirs = []
        if (Config.paths.picturesDir.length > 0) dirs.push(Config.paths.picturesDir)
        if (Config.paths.videosDir.length > 0) dirs.push(Config.paths.videosDir)
        if (dirs.length > 0)
            Quickshell.execDetached(["mkdir", "-p"].concat(dirs))
    }

    Component.onCompleted: {
        ensureOutputDirs()
    }

    // Best-effort cleanup so a clean exit leaves no handshake or preview files.
    Component.onDestruction: {
        if (root.runtimeDir.length === 0)
            return
        Quickshell.execDetached(["rm", "-f",
            root.imagePathFile,
            root.geometryFile,
            root.runtimeDir + "/native-capture.png",
            root.runtimeDir + "/native-preview.png"])
    }

    property Process pathReader: Process {
        running: false
        command: ["cat", root.imagePathFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim()
                if (p.length > 0) {
                    root.tempImagePath = p
                    root.captureDate = new Date()
                    root.popupOpen = true
                }
            }
        }
    }

    function openScreenshot() {
        if (!screenshotAvailable) {
            Notifs.notify("Screenshot unavailable", "Install grim and slurp to capture the screen.", "camera-photo")
            return
        }
        if (root.imagePathFile.length === 0) {
            Notifs.notify("Screenshot unavailable", "The runtime directory is not available.", "dialog-error")
            return
        }
        isScreenshotMode = true
        pathReader.running = true
    }

    function openRecord() {
        if (!recordingAvailable) {
            Notifs.notify("Recording unavailable", "Install wf-recorder to record the screen.", "media-record")
            return
        }
        if (root.imagePathFile.length === 0) {
            Notifs.notify("Recording unavailable", "The runtime directory is not available.", "dialog-error")
            return
        }
        isRecording = false
        recordTimer.stop()
        isScreenshotMode = false
        const now = new Date()
        root.captureDate = now
        root.recordPath = Config.paths.videosDir + "/quickmuse-"
            + Qt.formatDateTime(now, "yyyy-MM-dd_HH-mm-ss") + ".mp4"
        pathReader.running = true
    }

    function saveScreenshot() {
        const dateStr = Qt.formatDateTime(root.captureDate, "yyyy-MM-dd_HH-mm-ss")
        const dest = Config.paths.picturesDir + "/quickmuse-" + dateStr + ".png"
        
        Quickshell.execDetached(["cp", root.tempImagePath, dest])
        Notifs.notify("Screenshot Saved", "Saved to " + dest, "camera-photo")
        root.popupOpen = false
    }

    function copyScreenshot() {
        copyProc.running = true
    }

    property Process copyProc: Process {
        running: false
        command: ["sh", "-c", 'wl-copy --type image/png < "$1"',
            "quickmuse-capture", root.tempImagePath]
        
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0) console.warn("[Capture] Copy error:", text.trim())
            }
        }
        
        onExited: (code) => {
            if (code === 0) {
                console.log("[Capture] Image copied to clipboard successfully.")
                root.popupOpen = false
            } else {
                console.warn("[Capture] wl-copy failed with code:", code)
            }
        }
    }

    function stopRecording() {
        if (recordProc.running)
            recordProc.signal(2) // SIGINT, only to the recorder we started
        isRecording = false
        recordTimer.stop()
        root.popupOpen = false
        verifyFileTimer.restart()
    }

    property Timer verifyFileTimer: Timer {
        interval: 1200
        onTriggered: {
            checkFileProc.running = true
        }
    }

    property Process checkFileProc: Process {
        command: ["sh", "-c", 'test -s "$1"', "quickmuse-capture", root.recordPath]
        onExited: (code) => {
            const ok = code === 0
            Notifs.notify(
                ok ? "Recording Saved" : "Recording Failed",
                ok ? "Saved to " + root.recordPath
                   : "File not written — see Quickshell logs",
                ok ? "media-record" : "dialog-error")
        }
    }

    function startRecording() {
        let cmd = "wf-recorder -g \"$1\" -f \"$2\""
        const args = ["quickmuse-capture", root.geometry, root.recordPath]
        
        if (mouseEnabled) cmd += " -C"
        if (micEnabled && root.defaultMic.length === 0) {
            console.warn("[Capture] defaultMic vazio, áudio ignorado")
            micEnabled = false
        }
        if (sysAudioEnabled && root.defaultMonitor.length === 0) {
            console.warn("[Capture] defaultMonitor vazio, áudio ignorado")
            sysAudioEnabled = false
        }
        if (micEnabled && sysAudioEnabled) {
            cmd += " --audio=" + root.defaultMic + " --audio=" + root.defaultMonitor
        } else if (micEnabled) {
            cmd += " --audio=" + root.defaultMic
        } else if (sysAudioEnabled) {
            cmd += " --audio=" + root.defaultMonitor
        }
        
        recordProc.command = ["sh", "-c", cmd].concat(args)
        recordProc.running = true
        isRecording = true
        recordTime = 0
        recordTimer.start()
    }

    property Process recordProc: Process {
        running: false
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    console.warn("[Capture] wf-recorder stderr:", text.trim())
            }
        }
        onExited: (code) => {
            console.log("[Capture] wf-recorder exited:", code)
            if (code !== 0 && root.isRecording) {
                // morreu antes do stop — aborta estado
                root.isRecording = false
                root.recordTimer.stop()
                root.popupOpen = false
            }
        }
    }
    property Timer recordTimer: Timer {
        interval: 1000
        repeat: true
        onTriggered: root.recordTime++
    }
}