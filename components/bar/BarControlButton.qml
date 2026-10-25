import QtQuick
import "../../services"

Rectangle {
    id: btn

    property string icon: ""
    property color foreground: Theme.text
    property color accent: "transparent"
    property bool available: true
    property int size: Theme.buttonSize
    property int iconSize: Math.round(size * 0.5)

    signal clicked()

    width: size
    height: size
    radius: width / 2

    color: !available
           ? "transparent"
           : (accent !== "transparent"
              ? (mouse.containsMouse ? Qt.lighter(accent, 1.2) : accent)
              : (mouse.containsMouse
                 ? Theme.alpha(Theme.text, 0.18)
                 : Theme.alpha(Theme.text, 0.08)))
    opacity: available ? 1.0 : 0.3
    scale: mouse.pressed && available ? 0.9 : 1.0

    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text: btn.icon
        color: btn.foreground
        font.family: Theme.nerdFont
        font.pixelSize: btn.iconSize
        font.weight: Font.Medium
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.available
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}