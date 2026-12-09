import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

Item {
    id: root

    property color barColor: "#ffffff"
    property int bars: 16
    property string cavaConfig: Quickshell.shellPath("assets/cava/paraelio-shell-bar.ini")
    readonly property bool cavaAvailable: (Config.moduleEnabled("cava") || Config.moduleAuto("cava"))
                                      && Capabilities.cava
    property int failures: 0
    property bool stopped: false
    readonly property bool canRun: cavaAvailable && !stopped

    onCanRunChanged: if (canRun && visible) cavaProc.running = true
    onVisibleChanged: {
        if (visible) {
            stopped = false
            failures = 0
            if (canRun) cavaProc.running = true
        }
    }

    
    property var values: new Array(bars).fill(0)

    Process {
        id: cavaProc
        running: root.canRun && root.visible
        command: ["cava", "-p", root.cavaConfig]
        stdout: SplitParser {
            onRead: (line) => {
                const cleaned = line.trim().replace(/;+$/, "")
                if (!cleaned) return
                root.failures = 0
                const parts = cleaned.split(";")
                const next = []
                for (let i = 0; i < root.bars; i++)
                    next.push(parseInt(parts[i]) || 0)
                root.values = next
            }
        }
        onExited: (code) => {
            if (!root.canRun || !root.visible)
                return
            root.failures++
            if (root.failures >= 5) {
                root.stopped = true
                console.warn("[MiniCava] cava failed 5 times; visualizer disabled")
                return
            }
            restartTimer.interval = Math.min(1000 * root.failures, 5000)
            restartTimer.restart()
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: {
            if (root.canRun && root.visible)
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