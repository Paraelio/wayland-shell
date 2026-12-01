import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../../services"

PanelWindow {
    id: root

    signal notificationRequested()
    signal wifiPickRequested()
    signal bluetoothPickRequested()
    signal powerMenuRequested() 

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Auto
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickmuse-bar"

    
    // BarMusicWidget {
    //     anchors {
    //         top: parent.top
    //         topMargin: Theme.barMargin
    //         left: parent.left
    //         leftMargin: Theme.barEdgeMargin
    //     }
    //     visible: MprisBridge.hasPlayer
    //     player: MprisBridge.player
    // }

    
    BarPill {
        anchors {
            top: parent.top
            topMargin: Theme.barMargin
            horizontalCenter: parent.horizontalCenter
            horizontalCenterOffset: -parent.width * 0.04 
        }
        hPadding: Math.round(10 * Theme.barScale)
        spacing: Math.round(4 * Theme.barScale)

        BarWorkspaces { }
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