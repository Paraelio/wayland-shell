import QtQuick
import "../../services"

Rectangle {
    id: root

    signal clicked()
    signal rightClicked()

    property int size: Math.round(24 * Theme.barScale)

    width: size
    height: size
    radius: width / 2
    color: hover.hovered ? Theme.alpha(Theme.text, 0.12) : "transparent"

    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text: Notifs.dnd ? Theme.glyphBellOff : Theme.glyphBell
        color: Notifs.dnd ? Theme.red : Theme.text
        font.family: Theme.nerdFont
        font.pixelSize: Math.round(14 * Theme.barScale)
    }

    
    Rectangle {
        anchors { top: parent.top; right: parent.right; margins: -3 }
        width: 14
        height: 14
        radius: 7
        color: Theme.red
        visible: Notifs.history.length > 0 && !Notifs.dnd

        Text {
            anchors.centerIn: parent
            text: Notifs.history.length > 9 ? "9+" : Notifs.history.length
            color: Theme.crust
            font.pixelSize: 8
            font.weight: Font.Bold
        }
    }

    HoverHandler { id: hover }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: (eventPoint, button) => {
            if (button === Qt.RightButton)
                root.rightClicked()
            else
                root.clicked()
        }
    }
}