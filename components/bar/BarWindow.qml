import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../../services"

PanelWindow {
    id: root

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Auto
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickmuse-bar"

    property string powermenuScript: Quickshell.env("HOME") + "/.config/waybar/scripts/powermenu.sh"

    function openPowerMenu() {
        Quickshell.execDetached(["sh", "-c", root.powermenuScript])
    }

    BarPill {
        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            left: parent.left
            leftMargin: Theme.barEdgeMargin
        }
        hPadding: Math.round(10 * Theme.barScale)
        spacing: Math.round(4 * Theme.barScale)

        BarWorkspaces { }
    }

    BarMusicWidget {
        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            horizontalCenter: parent.horizontalCenter
        }
        player: Mpris.players.values[0] ?? null
    }

    Row {
        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            right: parent.right
            rightMargin: Theme.barEdgeMargin
        }
        spacing: Theme.barGap

        BarPill { BarClock { } }

        BarPill { island: true; BarSystem { } }
        BarPill { island: true; BarConnect { } }
        BarPill { island: true; BarTray { } }

        BarPill {
            hPadding: Math.round(8 * Theme.barScale)
            BarPowerButton {
                onClicked: root.openPowerMenu()
            }
        }
    }
}