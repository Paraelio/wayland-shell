import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
pragma Singleton

QtObject {
    id: root

    // Fixed allowlist. Never pass user data to the probe.
    readonly property var tools: ["cava", "cliphist", "wl-copy", "wl-paste", "grim", "slurp", "wf-recorder", "hyprlock", "swaylock", "brightnessctl", "canberra-gtk-play", "paplay", "powerprofilesctl", "xdg-terminal-exec", "foot", "kitty", "alacritty", "wezterm", "sddm", "sddm-greeter-qt6", "sddm-greeter-qt5", "pkexec", "paraelio-sddm-helper"]
    property var detected: ({
    })
    property bool probing: false
    readonly property bool pipewire: Pipewire.ready
    readonly property bool bluetooth: !!Bluetooth.defaultAdapter
    readonly property bool networking: !!Networking.backend
    readonly property bool upower: !!UPower.displayDevice
    readonly property bool cava: has("cava")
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
    readonly property bool paplay: has("paplay")
    readonly property bool powerProfiles: has("powerprofilesctl")
    readonly property bool sddm: has("sddm")
    readonly property bool sddmGreeterQt6: has("sddm-greeter-qt6")
    readonly property bool sddmGreeterQt5: has("sddm-greeter-qt5")
    readonly property bool pkexec: has("pkexec")
    readonly property bool sddmHelper: has("paraelio-sddm-helper")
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
    property Process probe

    probe: Process {
        running: true
        command: ["sh", "-c", "for t in \"$@\"; do " + "if command -v \"$t\" >/dev/null 2>&1; then printf '%s=1\\n' \"$t\"; " + "else printf '%s=0\\n' \"$t\"; fi; done", "paraelio-shell-capabilities"].concat(root.tools)
        onStarted: root.probing = true
        onExited: root.probing = false

        stdout: StdioCollector {
            onStreamFinished: root.parseProbe(text)
        }

    }

    function has(name) : bool {
        return detected[name] === true;
    }

    function statusJson() : string {
        return JSON.stringify(status);
    }

    function parseProbe(text) {
        const next = {
        };
        const lines = (text || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line.length === 0)
                continue;

            const eq = line.indexOf("=");
            if (eq < 0)
                continue;

            next[line.substring(0, eq)] = line.substring(eq + 1) === "1";
        }
        root.detected = next;
    }

}
