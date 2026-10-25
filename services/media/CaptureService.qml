pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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

    property string defaultMic: ""
    property string defaultMonitor: ""

    Component.onCompleted: {
        fetchAudioDevices()
        Quickshell.execDetached(["sh", "-c", "mkdir -p ~/Pictures ~/Videos"])
    }

    function fetchAudioDevices() {
        audioProc.running = true
    }

    property Process audioProc: Process {
        running: false
        command: ["sh", "-c", "echo $(pactl get-default-source) && echo $(pactl get-default-sink).monitor"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines.length >= 2) {
                    root.defaultMic = lines[0]
                    root.defaultMonitor = lines[1]
                }
            }
        }
    }

    property Process pathReader: Process {
        running: false
        command: ["sh", "-c", "cat /tmp/quickmuse_image_path"]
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
        isScreenshotMode = true
        pathReader.running = true
    }

    function openRecord() {
        isRecording = false
        recordTimer.stop()
        isScreenshotMode = false
        const now = new Date()
        root.captureDate = now
        root.recordPath = Quickshell.env("HOME") + "/Videos/quickmuse-"
            + Qt.formatDateTime(now, "yyyy-MM-dd_HH-mm-ss") + ".mp4"
        pathReader.running = true
    }

    function saveScreenshot() {
        const dateStr = Qt.formatDateTime(root.captureDate, "yyyy-MM-dd_HH-mm-ss")
        const dest = Quickshell.env("HOME") + "/Pictures/quickmuse-" + dateStr + ".png"
        
        Quickshell.execDetached(["cp", root.tempImagePath, dest])
        
        Quickshell.execDetached([
            "notify-send", 
            "-a", "Capture", 
            "-i", root.tempImagePath, 
            "Screenshot Saved", 
            "Saved to " + dest
        ])
        
        root.popupOpen = false
    }

    function copyScreenshot() {
        copyProc.running = true
    }

    property Process copyProc: Process {
        running: false
        command: ["sh", "-c", "wl-copy --type image/png < " + root.tempImagePath]
        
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
    Quickshell.execDetached(["pkill", "-INT", "wf-recorder"])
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
        command: ["sh", "-c", "test -s \"" + root.recordPath + "\""]
        onExited: (code) => {
            const ok = code === 0
            Quickshell.execDetached([
                "notify-send", "-a", "Capture",
                "-i", ok ? "media-record" : "dialog-error",
                ok ? "Recording Saved" : "Recording Failed",
                ok ? "Saved to " + root.recordPath
                : "File not written — see Quickshell logs"
            ])
        }
    }

    function startRecording() {
        let geoCmd = "$(cat /tmp/quickmuse_geometry)"
        let cmd = "wf-recorder -g \"" + geoCmd + "\" -f \"" + root.recordPath + "\""
        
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
        
        recordProc.command = ["sh", "-c", cmd]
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