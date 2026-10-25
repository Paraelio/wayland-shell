import QtQuick
import Quickshell.Services.SystemTray
import "../../services"

Row {
    id: root
    spacing: Math.round(8 * Theme.barScale)

    // Equivalente ao "show-passive-items: true" do Waybar
    property bool includePassive: true

    Repeater {
        model: SystemTray.items

        Item {
            required property var modelData

            readonly property bool passive: modelData.category === "Passive"
            readonly property bool attention: modelData.category === "NeedsAttention"

            width: Theme.trayIconSize
            height: Theme.trayIconSize
            anchors.verticalCenter: parent.verticalCenter
            visible: root.includePassive || !passive

            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                radius: Math.round(6 * Theme.barScale)
                color: Theme.red
                visible: attention
                z: -1
            }

            Image {
                anchors.fill: parent
                source: modelData.icon
                sourceSize.width: Theme.trayIconSize
                sourceSize.height: Theme.trayIconSize
                smooth: true
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton)
                        modelData.display(parent, 0, parent.height)
                    else
                        modelData.activate()
                }
            }
        }
    }
}