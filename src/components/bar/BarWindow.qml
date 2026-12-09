import "../../services"
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Wayland._IdleInhibitor

PanelWindow {
    id: root

    signal notificationRequested()
    signal wifiPickRequested()
    signal bluetoothPickRequested()
    signal powerMenuRequested()

    implicitHeight: Theme.barHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Auto
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "paraelio-shell-bar"

    IdleInhibitor {
        window: root
        enabled: Audio.idleInhibited
    }

    anchors {
        top: true
        left: true
        right: true
    }

    BarMusicWidget {
        player: MprisBridge.player

        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            left: parent.left
            leftMargin: Theme.barEdgeMargin
        }

    }

    BarPill {
        hPadding: Math.round(10 * Theme.barScale)
        spacing: Math.round(4 * Theme.barScale)

        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            horizontalCenter: parent.horizontalCenter
            horizontalCenterOffset: -parent.width * 0.04
        }

        BarWorkspaces {
        }

    }

    Row {
        spacing: Theme.barGap

        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            right: parent.right
            rightMargin: Theme.barEdgeMargin
        }

        BarPill {
            BarClock {
            }

        }

        BarPill {
            island: true

            BarSystem {
            }

        }

        BarPill {
            island: true

            BarConnect {
                onWifiPickRequested: root.wifiPickRequested()
                onBluetoothPickRequested: root.bluetoothPickRequested()
            }

        }

        BarPill {
            BarNotificationButton {
                onClicked: root.notificationRequested()
                onRightClicked: Notifs.toggleDnd()
            }

        }

        BarPill {
            hPadding: Math.round(8 * Theme.barScale)

            BarPowerButton {
                onClicked: root.powerMenuRequested()
            }

        }

    }

}
