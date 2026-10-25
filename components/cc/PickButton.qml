import QtQuick
import QtQuick.Layouts
import "../../services"

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color accent: Theme.blue

    signal clicked()

    radius: 12
    color: hover.hovered
           ? Theme.alpha(root.accent, 0.16)
           : Theme.alpha(Theme.text, 0.05)
    border.width: 1
    border.color: Theme.alpha(Theme.text, 0.06)

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            color: root.accent
            font.family: Theme.nerdFont
            font.pixelSize: Math.round(14 * Theme.barScale)
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.label
            color: Theme.text
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontXs
            font.weight: Font.Medium
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: "\uf054"
            color: Theme.alpha(Theme.text, 0.35)
            font.family: Theme.nerdFont
            font.pixelSize: Math.round(8 * Theme.barScale)
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.clicked() }
}