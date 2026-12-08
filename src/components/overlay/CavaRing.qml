import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"



Item {
    id: root

    property bool active: false
    readonly property bool enabled: (Config.moduleEnabled("cava") || Config.moduleAuto("cava"))
                                     && Capabilities.cava
    readonly property bool unavailable: active && !enabled
    property color barColor: "#ffffff"
    property color messageColor: Qt.rgba(1, 1, 1, 0.55)
    property int barCount: 64
    property var values: new Array(64).fill(0)

    
    property real innerRadius: 216
    
    property real maxBarLength: 64
    property real barWidth: Math.max(4, Math.round(Math.min(width, height) * 0.014))

    readonly property string cavaConfig: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME")
        const home = Quickshell.env("HOME")
        const base = (xdg && xdg.length > 0) ? xdg : (home + "/.config")
        return base + "/cava/quickshell.ini"
    }

    property bool failed: false
    readonly property bool running: cava.running
    readonly property int frames: frameCount
    property int frameCount: 0

    onActiveChanged: {
        if (!active) {
            values = new Array(64).fill(0)
            failed = false
            frameCount = 0
        }
    }

    function handleFrame(line) {
        if (!line)
            return

        const parts = line.trim().split(";")
        if (parts.length < 4)
            return

        const next = new Array(barCount)
        for (let i = 0; i < barCount; ++i) {
            const raw = i < parts.length ? Number(parts[i]) : 0
            next[i] = isNaN(raw) ? 0 : Math.max(0, Math.min(100, raw))
        }
        values = next
        frameCount++
    }

    Process {
        id: cava
        running: root.active && root.enabled
        command: ["cava", "-p", root.cavaConfig]

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => root.handleFrame(line)
        }

        onExited: (exitCode, exitStatus) => {
            if (root.active && root.enabled)
                root.failed = true
        }
    }

    Repeater {
        model: root.barCount

        delegate: Item {
            required property int index

            width: root.width
            height: root.height
            rotation: index * 360 / root.barCount

            Rectangle {
                readonly property real level: Math.max(0, Math.min(100, root.values[index] || 0)) / 100

                width: root.barWidth
                
                
                height: Math.max(3, root.maxBarLength * Math.pow(level, 0.78))
                x: (root.width - width) / 2
                y: root.height / 2 - root.innerRadius - height
                radius: width / 2

                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: Qt.lighter(root.barColor, 1.55)
                    }
                    GradientStop {
                        position: 0.55
                        color: root.barColor
                    }
                    GradientStop {
                        position: 1.0
                        color: Qt.darker(root.barColor, 1.35)
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 55
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }

    Text {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
        }
        visible: root.failed || root.unavailable
        text: root.unavailable
              ? "CAVA not installed"
              : "CAVA unavailable — check ~/.config/cava/quickshell.ini"
        color: root.messageColor
        font.family: "Noto Sans"
        font.pixelSize: 13
    }
}
