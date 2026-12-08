pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../services"

QtObject {
    id: root

    property string kind: ""
    property int value: -1
    property bool muted: false
    property bool active: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int liveValue: sinkAudio
                                     ? Math.round((sinkAudio.volume || 0) * 100)
                                     : -1
    readonly property bool liveMuted: sinkAudio ? sinkAudio.muted === true : false

    property bool firstVolRead: true
    property bool firstBrightnessRead: true

    onLiveValueChanged: root.maybeShowVolume()
    onLiveMutedChanged: root.maybeShowVolume()

    function maybeShowVolume(): void {
        if (liveValue < 0)
            return
        if (root.firstVolRead) {
            root.firstVolRead = false
            return
        }
        if (root.kind !== "brightness" || !root.active)
            root.showVolume(root.liveValue, root.liveMuted)
    }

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
