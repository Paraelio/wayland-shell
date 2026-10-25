import QtQuick

Rectangle {
    id: root

    property string icon: ""
    property color accent: "#ffffff"
    property color foreground: "#ffffff"
    property bool flat: true
    property bool checked: false
    property bool available: true
    property bool focused: false
    property int size: 54
    property int iconSize: Math.round(size * 0.42)

    signal clicked()

    width: size
    height: size
    radius: width / 2

    // Anel de foco (externo). Desenhado antes dos outros filhos para não
    // interferir no empilhamento interno — a parte visível fica fora do
    // círculo do botão.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Qt.rgba(1, 1, 1, 0.88)
        opacity: root.focused ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
    }

    color: checked
           ? (mouse.containsMouse && available ? Qt.lighter(accent, 1.12) : accent)
           : (flat
              ? (mouse.containsMouse && available
                 ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.16)
                 : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.06))
              : (mouse.containsMouse && available ? Qt.lighter(accent, 1.12) : accent))
    border.width: 1
    border.color: checked
                  ? Qt.rgba(1, 1, 1, 0.3)
                  : (flat
                     ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.14)
                     : Qt.rgba(1, 1, 1, 0.3))
    opacity: available ? 1 : 0.32
    scale: mouse.pressed && available ? 0.93 : (mouse.containsMouse && available ? 1.06 : 1.0)

    Behavior on scale {
        NumberAnimation {
            duration: 110
            easing.type: Easing.OutCubic
        }
    }

    Behavior on color {
        ColorAnimation { duration: 130 }
    }

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.icon === "▶" ? 2 : 0
        text: root.icon
        color: root.foreground
        font.family: "Noto Sans Symbols 2"
        font.pixelSize: root.iconSize
        font.weight: Font.Medium
        visible: root.icon.length > 0
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        z: 10
        enabled: root.available
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}