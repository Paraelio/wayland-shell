import QtQuick
import QtQuick.Layouts
import "../../services"

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color accent: Theme.text

    signal clicked()

    radius: 10
    color: hover.hovered
           ? Theme.alpha(root.accent, 0.18)
           : Theme.alpha(Theme.text, 0.05)
    border.width: 1
    border.color: Theme.alpha(Theme.text, 0.06)

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 8

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            color: root.accent
            font.family: Theme.nerdFont
            font.pixelSize: Math.round(16 * Theme.barScale)
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.label
            color: Theme.text
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontSm
            font.weight: Font.Medium
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.clicked() }
}