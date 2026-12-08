pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

QtObject {
    id: root

    // Fixed allowlist. Never pass user data to the probe.
    readonly property var tools: [
        "cava", "magick", "cliphist", "wl-copy", "wl-paste", "grim", "slurp",
        "wf-recorder", "hyprlock", "swaylock", "brightnessctl",
        "canberra-gtk-play", "notify-send", "kalker", "fd", "waypaper",
        "pavucontrol"
    ]

    property var detected: ({})
    property bool probing: false

    readonly property bool pipewire: Pipewire.ready
    readonly property bool bluetooth: !!Bluetooth.defaultAdapter
    readonly property bool networking: !!Networking.backend
    readonly property bool upower: !!UPower.displayDevice

    function has(name): bool {
        return detected[name] === true
    }

    readonly property bool cava: has("cava")
    readonly property bool magick: has("magick")
    readonly property bool cliphist: has("cliphist")
    readonly property bool wlCopy: has("wl-copy")
    readonly property bool wlPaste: has("wl-paste")
    readonly property bool grim: has("grim")
    readonly property bool slurp: has("slurp")
    readonly property bool wfRecorder: has("wf-recorder")
    readonly property bool hyprlock: has("hyprlock")
    readonly property bool swaylock: has("swaylock")
    readonly property bool brightnessctl: has("brightnessctl")
    readonly property bool canberra: has("canberra-gtk-play")
    readonly property bool notifySend: has("notify-send")
    readonly property bool kalker: has("kalker")
    readonly property bool fd: has("fd")
    readonly property bool waypaper: has("waypaper")
    readonly property bool pavucontrol: has("pavucontrol")

    readonly property bool clipboardAvailable: cliphist && wlCopy
    readonly property bool screenshotAvailable: grim && slurp
    readonly property bool recordingAvailable: wfRecorder

    readonly property var status: ({
        "tools": detected,
        "services": {
            "pipewire": pipewire,
            "bluetooth": bluetooth,
            "networking": networking,
            "upower": upower
        }
    })

    function statusJson(): string {
        return JSON.stringify(status)
    }

    function parseProbe(text): void {
        const next = {}
        const lines = (text || "").split("\n")
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (line.length === 0)
                continue
            const eq = line.indexOf("=")
            if (eq < 0)
                continue
            next[line.substring(0, eq)] = line.substring(eq + 1) === "1"
        }
        root.detected = next
    }

    property Process probe: Process {
        running: true
        command: ["sh", "-c",
            "for t in \"$@\"; do " +
            "if command -v \"$t\" >/dev/null 2>&1; then printf '%s=1\\n' \"$t\"; " +
            "else printf '%s=0\\n' \"$t\"; fi; done",
            "quickmuse-capabilities"].concat(root.tools)
        stdout: StdioCollector {
            onStreamFinished: root.parseProbe(text)
        }
        onStarted: root.probing = true
        onExited: root.probing = false
    }
}
