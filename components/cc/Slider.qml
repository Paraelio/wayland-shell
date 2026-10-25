import QtQuick
import QtQuick.Layouts
import "../../services"

Item {
    id: root

    property string icon: ""
    property string label: ""
    property int value: 0
    property color accent: Theme.lavender
    property bool muted: false

    
    
    
    property int displayValue: value
    onValueChanged: if (!dragArea.dragging) displayValue = value

    signal moved(int newValue)
    signal muteToggled()

    implicitHeight: 52

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20

                Text {
                    anchors.centerIn: parent
                    text: root.icon
                    color: root.muted ? Theme.volMuted : Theme.text
                    font.family: Theme.nerdFont
                    font.pixelSize: Theme.fontMd
                }

                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onTapped: root.muteToggled()
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.label
                color: Theme.alpha(Theme.text, 0.7)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontSm
            }

            Text {
                text: root.displayValue + "%"
                color: root.muted ? Theme.volMuted : Theme.text
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontSm
                font.weight: Font.DemiBold
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 12

            Rectangle {
                id: track
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 8
                radius: 4
                color: Theme.alpha(Theme.text, 0.12)
            }

            Rectangle {
                id: fillRect
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, track.width * root.displayValue / 100)
                height: 8
                radius: 4
                color: root.muted ? Theme.volMuted : root.accent
            }

            Rectangle {
                width: 16
                height: 16
                radius: 8
                color: Theme.text
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(track.width - width,
                        (track.width - width) * root.displayValue / 100))
            }

            MouseArea {
                id: dragArea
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
                    root.moved(v)
                }
                onReleased: () => dragging = false
                onPositionChanged: (mouse) => {
                    if (!dragging) return
                    const v = compute(mouse.x)
                    root.displayValue = v
                    root.moved(v)
                }
                onWheel: (wheel) => {
                    const d = wheel.angleDelta.y > 0 ? 5 : -5
                    const v = Math.max(0, Math.min(100, root.displayValue + d))
                    root.displayValue = v
                    root.moved(v)
                }
            }
        }
    }
}