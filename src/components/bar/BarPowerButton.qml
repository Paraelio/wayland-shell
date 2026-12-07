import QtQuick
import "../../services"

Rectangle {
    id: root

    signal clicked()

    property int size: Math.round(24 * Theme.barScale)

    width: size
    height: size
    radius: width / 2
    color: hover.hovered ? Theme.alpha(Theme.red, 0.20) : "transparent"

    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text: Theme.glyphPower
        color: Theme.red
        font.family: Theme.nerdFont
        font.pixelSize: Math.round(16 * Theme.barScale)
        font.weight: Font.Medium
    }

    HoverHandler { id: hover }
    TapHandler { onTapped: root.clicked() }
}