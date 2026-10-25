import QtQuick
import QtQuick.Layouts
import "../../services"

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property color accent: Theme.blue

    signal toggled()

    radius: 12
    color: root.active
           ? Theme.alpha(root.accent, 0.22)
           : (hover.hovered ? Theme.alpha(Theme.text, 0.09)
                            : Theme.alpha(Theme.text, 0.04))
    border.width: 1
    border.color: root.active
                  ? Theme.alpha(root.accent, 0.45)
                  : Theme.alpha(Theme.text, 0.06)

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.icon
            color: root.active ? root.accent : Theme.alpha(Theme.text, 0.6)
            font.family: Theme.nerdFont
            font.pixelSize: Math.round(20 * Theme.barScale)
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.label
            color: root.active ? Theme.text : Theme.alpha(Theme.text, 0.55)
            font.family: "Noto Sans"
            font.pixelSize: Theme.fontXs
            font.weight: root.active ? Font.DemiBold : Font.Medium
        }
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.toggled() }
}