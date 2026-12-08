import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

Item {
    id: root

    property color barColor: "#ffffff"
    property int bars: 16
    property string cavaConfig: Quickshell.env("HOME") + "/.config/cava/quickmuse-bar.ini"
    readonly property bool enabled: (Config.moduleEnabled("cava") || Config.moduleAuto("cava"))
                                      && Capabilities.cava

    
    property var values: new Array(bars).fill(0)

    Process {
        id: cavaProc
        running: root.enabled
        command: ["cava", "-p", root.cavaConfig]
        stdout: SplitParser {
            onRead: (line) => {
                const cleaned = line.trim().replace(/;+$/, "")
                if (!cleaned) return
                const parts = cleaned.split(";")
                const next = []
                for (let i = 0; i < root.bars; i++)
                    next.push(parseInt(parts[i]) || 0)
                root.values = next
            }
        }
        onExited: (code) => {
            if (root.enabled)
                restartTimer.restart()
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: {
            if (root.enabled)
                cavaProc.running = true
        }
    }

    Row {
        anchors.fill: parent
        spacing: 1

        Repeater {
            model: root.bars

            Rectangle {
                required property int index

                width: (root.width - (root.bars - 1)) / root.bars
                height: Math.max(2, root.height * (root.values[index] || 0) / 100)
                anchors.bottom: parent.bottom
                color: root.barColor
                radius: width / 2

                Behavior on height {
                    NumberAnimation {
                        duration: 60
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }
}