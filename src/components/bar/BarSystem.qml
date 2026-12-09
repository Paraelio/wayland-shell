import "../../services"
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Row {
    id: root

    property int cpuValue: -1
    property var cpuPrevious: null
    property real memValue: -1
    property real memTotal: -1

    readonly property int powerProfile:
        Capabilities.powerProfiles ? PowerProfiles.profile : -1
    readonly property string perfText: {
        if (powerProfile === PowerProfile.Performance) return "Perf"
        if (powerProfile === PowerProfile.PowerSaver) return "Saver"
        return "Balanced"
    }
    readonly property string perfClass: {
        if (powerProfile === PowerProfile.Performance) return "performance"
        if (powerProfile === PowerProfile.PowerSaver) return "low-power"
        return "balanced"
    }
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

    function cyclePowerProfile(): void {
        if (!Capabilities.powerProfiles)
            return
        if (powerProfile === PowerProfile.Performance)
            PowerProfiles.profile = PowerProfile.PowerSaver
        else if (powerProfile === PowerProfile.PowerSaver)
            PowerProfiles.profile = PowerProfile.Balanced
        else
            PowerProfiles.profile = PowerProfile.Performance
    }

    spacing: Math.round(10 * Theme.barScale)

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink ? sink.audio : null
    readonly property int volValue: sinkAudio
                                    ? Math.round((sinkAudio.volume || 0) * 100)
                                    : -1
    readonly property bool volMuted: sinkAudio ? sinkAudio.muted === true : false
    readonly property string volKind: {
        if (!sink)
            return "speaker"
        const props = sink.properties || {}
        const blob = ((sink.name || "") + " " + (sink.description || "") + " "
                      + (props["device.icon_name"] || "")).toLowerCase()
        if (blob.indexOf("bluez") >= 0 || blob.indexOf("bluetooth") >= 0)
            return "bluetooth"
        if (blob.indexOf("headphone") >= 0 || blob.indexOf("headset") >= 0)
            return "headphone"
        return "speaker"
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
                    if (root.sinkAudio)
                        root.sinkAudio.muted = !root.sinkAudio.muted
                } else {
                    Quickshell.execDetached(["quickshell", "-c", "paraelio-shell",
                                             "ipc", "call", "controlcenter", "open"])
                }
            }
            onWheel: (wheel) => {
                if (!root.sinkAudio)
                    return
                const delta = wheel.angleDelta.y > 0 ? 0.02 : -0.02
                root.sinkAudio.volume = Math.max(0, Math.min(1,
                    (root.sinkAudio.volume || 0) + delta))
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

    Item {
        id: perfItem

        visible: Capabilities.powerProfiles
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
            onClicked: root.cyclePowerProfile()
        }

    }

}
