import QtQuick
import Quickshell
import "../../../services"

Rectangle {
    id: root

    property string label: ""
    property string glyph: ""
    property bool primary: false
    property bool danger: false

    signal clicked

    implicitHeight: 46
    radius: 10
    color: {
        if (!root.enabled)
            return Theme.alpha(Theme.text, 0.04);

        if (root.primary)
            return Theme.alpha(Theme.blue, hover.hovered ? 0.95 : 0.78);

        if (root.danger)
            return Theme.alpha(Theme.red, hover.hovered ? 0.22 : 0.12);

        return Theme.alpha(Theme.text, hover.hovered ? 0.12 : 0.07);
    }
    border.width: 1
    border.color: root.primary ? Theme.alpha(Theme.blue, 0.5) : Theme.alpha(Theme.text, 0.08)
    opacity: root.enabled ? 1 : 0.55

    Behavior on color {
        ColorAnimation {
            duration: 90
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 10

        Text {
            visible: root.glyph.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            color: root.primary ? Theme.crust : (root.danger ? Theme.red : Theme.text)
            font.family: Theme.nerdFont
            font.pixelSize: Theme.fontMd
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.primary ? Theme.crust : Theme.text
            font.family: Theme.bodyFont
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
