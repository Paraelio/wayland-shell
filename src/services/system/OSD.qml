pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"
QtObject {
    id: root

    property string kind: ""
    property int value: -1
    property bool muted: false
    property bool active: false

    
    property bool firstVolRead: true
    property bool firstBrightnessRead: true

    readonly property string icon: {
        if (kind === "brightness")
            return value >= 50 ? Theme.glyphSun : Theme.glyphSunLow
        if (kind === "volume") {
            if (muted || value === 0) return Theme.glyphVolumeMute
            if (value < 50) return Theme.glyphVolumeLow
            return Theme.glyphVolumeHigh
        }
        return ""
    }

    readonly property color accent:
        kind === "brightness" ? Theme.yellow : Theme.lavender

    property Timer hideTimer: Timer {
        interval: 1500
        onTriggered: root.active = false
    }

    function showVolume(v, m) {
        kind = "volume"
        value = v
        muted = m
        active = true
        hideTimer.restart()
    }

    function showBrightness(v) {
        kind = "brightness"
        value = v
        muted = false
        active = true
        hideTimer.restart()
    }

    
    property Process volSubscribe: Process {
        id: volSub
        running: true
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: (line) => {
                
                if (line.indexOf("'change'") !== -1
                        && line.indexOf(" on sink ") !== -1) {
                    volDebounce.restart()
                }
            }
        }
        onExited: volSubRestart.restart()
    }

    property Timer volSubRestart: Timer {
        interval: 2000
        onTriggered: volSub.running = true
    }

    
    
    property Timer volDebounce: Timer {
        interval: 50
        onTriggered: {
            if (volReader.running) {
                volDebounce.restart()
            } else {
                volReader.running = true
            }
        }
    }

    
    property Timer volPoll: Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: if (!volReader.running) volReader.running = true
    }

    property Process volReader: Process {
        id: volRead
        running: false
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim()
                if (!raw) return

                const m = raw.match(/Volume:\s+([\d.]+)/)
                if (!m) return

                const v = Math.round(parseFloat(m[1]) * 100)
                const isMuted = raw.indexOf("[MUTED]") !== -1

                if (root.firstVolRead) {
                    root.firstVolRead = false
                    root.value = v
                    root.muted = isMuted
                    return
                }

                if (v !== root.value || isMuted !== root.muted || root.kind !== "volume") {
                    if (root.kind !== "brightness" || !root.active)
                        root.showVolume(v, isMuted)
                }
            }
        }
    }

    
    property string backlightDev: ""
    property int brightnessValue: -1
    property int brightnessMax: -1

    property Process backlightFind: Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const dev = text.trim()
                if (!dev) return
                root.backlightDev = dev
                blMaxFile.path   = "/sys/class/backlight/" + dev + "/max_brightness"
                blValueFile.path = "/sys/class/backlight/" + dev + "/brightness"
            }
        }
    }

    property FileView blMaxFile: FileView {
        path: ""
        onTextChanged: {
            const v = parseInt(text().trim())
            if (!isNaN(v) && v > 0) root.brightnessMax = v
        }
    }

    property FileView blValueFile: FileView {
        path: ""
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = parseInt(text().trim())
            if (isNaN(v)) return

            if (root.firstBrightnessRead) {
                root.firstBrightnessRead = false
                root.brightnessValue = v
                return
            }

            if (v !== root.brightnessValue) {
                root.brightnessValue = v
                if (root.brightnessMax > 0)
                    root.showBrightness(Math.round(v * 100 / root.brightnessMax))
            }
        }
    }
}