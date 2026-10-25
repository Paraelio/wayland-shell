import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property color barColor: "#ffffff"
    property int bars: 16
    property string cavaConfig: Quickshell.env("HOME") + "/.config/cava/quickmuse-bar.ini"

    // Cada barra em [0, 100]. Zera quando não há áudio.
    property var values: new Array(bars).fill(0)

    Process {
        id: cavaProc
        running: true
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
            // Se o cava morrer (config inválida, sink indisponível), tenta
            // reiniciar em 1s. Se a config estiver permanentemente quebrada,
            // o loop só mantém a CPU ocupada — não há crash.
            restartTimer.restart()
        }
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: cavaProc.running = true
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