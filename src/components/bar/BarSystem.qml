import "../../services"
import QtQuick
import Quickshell
import Quickshell.Io

Row {
    id: root

    property string performanceStatusScript: Quickshell.env("HOME") + "/.config/waybar/scripts/performance-status.sh"
    property string performanceCycleScript: Quickshell.env("HOME") + "/.config/waybar/scripts/performance-cycle.sh"
    property int volValue: -1
    property bool volMuted: false
    property string volKind: "speaker"
    property int cpuValue: -1
    property var cpuPrevious: null
    property real memValue: -1
    property real memTotal: -1
    property string perfText: "--"
    property string perfClass: ""
    property string perfTooltip: ""
    readonly property color perfColor: {
        if (root.perfClass === "performance")
            return Theme.red;

        if (root.perfClass === "balanced")
            return Theme.yellow;

        if (root.perfClass === "low-power")
            return Theme.green;

        return Theme.text;
    }
    readonly property string perfGlyph: ""

    spacing: Math.round(10 * Theme.barScale)

    Process {
        id: volKindProc

        running: true
        command: ["sh", "-c", "export LC_ALL=C; " + "sink=$(pactl get-default-sink); " + "info=$(pactl list sinks | grep -A20 \"Name: $sink\" | head -40); " + "if echo \"$info\" | grep -qi 'bluez'; then echo bluetooth; " + "elif echo \"$info\" | grep -qiE 'headphone|headset|analog-output-headphones'; then echo headphone; " + "else echo speaker; fi"]

        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim();
                if (v === "bluetooth" || v === "headphone" || v === "speaker")
                    root.volKind = v;

            }
        }

    }

    Process {
        id: volProc

        running: true
        command: ["sh", "-c", "pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\\d+(?=%)' | head -1"]

        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text.trim());
                if (!isNaN(v))
                    root.volValue = v;

            }
        }

    }

    Process {
        id: volMuteProc

        running: true
        command: ["sh", "-c", "pactl get-sink-mute @DEFAULT_SINK@ | grep -oP '(yes|no)$'"]

        stdout: StdioCollector {
            onStreamFinished: root.volMuted = text.trim() === "yes"
        }

    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            volProc.running = true;
            volMuteProc.running = true;
            volKindProc.running = true;
        }
    }

    Timer {
        id: volRefreshTimer

        interval: 60
        onTriggered: {
            volProc.running = true;
            volMuteProc.running = true;
            volKindProc.running = true;
        }
    }

    Item {
        width: volRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: volRow

            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.volMuted ? Theme.glyphVolumeMute : (root.volKind === "bluetooth" || root.volKind === "headphone" ? Theme.glyphHeadphones : Theme.glyphVolumeHigh)
                color: root.volMuted ? Theme.volMuted : Theme.volColor
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.volValue >= 0 ? root.volValue + "%" : "--%"
                color: root.volMuted ? Theme.volMuted : root.volKind === "bluetooth" ? Theme.blue : Theme.volColor
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    Quickshell.execDetached(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]);
                    volRefreshTimer.restart();
                } else {
                    Quickshell.execDetached(["pavucontrol"]);
                }
            }
            onWheel: (wheel) => {
                const delta = wheel.angleDelta.y > 0 ? "+2%" : "-2%";
                Quickshell.execDetached(["pactl", "set-sink-volume", "@DEFAULT_SINK@", delta]);
                volRefreshTimer.restart();
            }
        }

    }

    Process {
        id: cpuProc

        running: true
        command: ["cat", "/proc/stat"]

        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim().split("\n")[0];
                const values = line.trim().split(/\s+/).slice(1).map(Number);
                if (values.length < 8)
                    return ;

                const total = values.slice(0, 8).reduce((a, b) => {
                    return a + b;
                }, 0);
                const idle = values[3];
                if (root.cpuPrevious !== null) {
                    const deltaTotal = total - root.cpuPrevious.total;
                    const deltaIdle = idle - root.cpuPrevious.idle;
                    if (deltaTotal > 0)
                        root.cpuValue = Math.round(100 * (deltaTotal - deltaIdle) / deltaTotal);

                }
                root.cpuPrevious = {
                    "total": total,
                    "idle": idle
                };
            }
        }

    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: cpuProc.running = true
    }

    Item {
        width: cpuRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: cpuRow

            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.glyphCpu
                color: root.cpuValue >= 90 ? Theme.red : root.cpuValue >= 70 ? Theme.yellow : Theme.cpuColor
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.cpuValue >= 0 ? root.cpuValue + "%" : "--%"
                color: root.cpuValue >= 90 ? Theme.red : root.cpuValue >= 70 ? Theme.yellow : Theme.cpuColor
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

        }

    }

    Process {
        id: memProc

        running: true
        command: ["sh", "-c", "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf \"%.1f %.1f\", (t-a)/1048576, t/1048576}' /proc/meminfo"]

        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                if (p.length === 2) {
                    root.memValue = parseFloat(p[0]);
                    root.memTotal = parseFloat(p[1]);
                }
            }
        }

    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: memProc.running = true
    }

    Item {
        width: memRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: memRow

            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.glyphMemory
                color: {
                    if (root.memTotal <= 0)
                        return Theme.memColor;

                    const pct = (root.memValue / root.memTotal) * 100;
                    if (pct >= 85)
                        return Theme.red;

                    if (pct >= 70)
                        return Theme.yellow;

                    return Theme.memColor;
                }
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.memValue >= 0 ? root.memValue.toFixed(1) + "G" : "--G"
                color: {
                    if (root.memTotal <= 0)
                        return Theme.memColor;

                    const pct = (root.memValue / root.memTotal) * 100;
                    if (pct >= 85)
                        return Theme.red;

                    if (pct >= 70)
                        return Theme.yellow;

                    return Theme.memColor;
                }
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

        }

    }

    Process {
        id: perfProc

        running: true
        command: ["sh", "-c", root.performanceStatusScript + " 2>/dev/null || echo '--'"]

        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                try {
                    const j = JSON.parse(t);
                    root.perfText = j.text || j.tooltip || "--";
                    root.perfClass = j.class || "";
                    root.perfTooltip = j.tooltip || "";
                } catch (e) {
                    root.perfText = t || "--";
                    root.perfClass = "";
                    root.perfTooltip = "";
                }
            }
        }

    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: perfProc.running = true
    }

    Process {
        id: perfCycleProc

        running: false
        onExited: perfProc.running = true
    }

    Item {
        id: perfItem

        width: perfRow.implicitWidth
        height: Math.round(24 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Row {
            id: perfRow

            anchors.centerIn: parent
            spacing: 4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.perfGlyph
                color: root.perfColor
                font.family: Theme.nerdFont
                font.pixelSize: Theme.fontMd
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.perfText
                color: root.perfColor
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                perfCycleProc.command = ["sh", "-c", root.performanceCycleScript];
                perfCycleProc.running = true;
            }
        }

    }

}
