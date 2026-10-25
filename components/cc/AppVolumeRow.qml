import QtQuick
import QtQuick.Layouts
import "../../services"

Item {
    id: root

    property var appData: null
    property int displayValue: appData ? appData.volume : 0
    onAppDataChanged: displayValue = appData ? appData.volume : 0

    implicitHeight: 38

    ColumnLayout {
        anchors.fill: parent
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.appData ? root.appData.name : ""
                color: Theme.text
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: root.displayValue + "%"
                color: root.appData && root.appData.muted
                       ? Theme.volMuted
                       : Theme.alpha(Theme.text, 0.6)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontXs
            }

            Rectangle {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                radius: 11
                color: muteHover.hovered
                       ? Theme.alpha(Theme.text, 0.14)
                       : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: (root.appData && root.appData.muted)
                          ? Theme.glyphVolumeMute
                          : Theme.glyphVolumeHigh
                    color: (root.appData && root.appData.muted)
                           ? Theme.volMuted
                           : Theme.alpha(Theme.text, 0.7)
                    font.family: Theme.nerdFont
                    font.pixelSize: 11
                }

                HoverHandler { id: muteHover }
                TapHandler {
                    onTapped: if (root.appData) Audio.toggleAppMute(root.appData.index)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 8

            Rectangle {
                id: track
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 4
                radius: 2
                color: Theme.alpha(Theme.text, 0.12)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: track.width * root.displayValue / 100
                height: 4
                radius: 2
                color: (root.appData && root.appData.muted)
                       ? Theme.volMuted
                       : Theme.lavender
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                property bool dragging: false

                function compute(mx) {
                    return Math.round(Math.max(0, Math.min(1, mx / width)) * 100)
                }

                onPressed: (mouse) => {
                    dragging = true
                    const v = compute(mouse.x)
                    root.displayValue = v
                    if (root.appData) Audio.setAppVolume(root.appData.index, v)
                }
                onReleased: dragging = false
                onPositionChanged: (mouse) => {
                    if (!dragging) return
                    const v = compute(mouse.x)
                    root.displayValue = v
                    if (root.appData) Audio.setAppVolume(root.appData.index, v)
                }
            }
        }
    }
}