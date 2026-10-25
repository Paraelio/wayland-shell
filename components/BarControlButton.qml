import QtQuick

Rectangle {
    id: btn

    property string icon: ""
    property color foreground: "#ffffff"
    property color accent: "transparent"
    property bool available: true
    property int size: 24
    property int iconSize: Math.round(size * 0.55)

    signal clicked()

    width: size
    height: size
    radius: width / 2

    color: !available
           ? "transparent"
           : (accent !== "transparent"
              ? (mouse.containsMouse ? Qt.lighter(accent, 1.2) : accent)
              : (mouse.containsMouse
                 ? Qt.rgba(1, 1, 1, 0.14)
                 : "transparent"))
    opacity: available ? 1.0 : 0.3
    scale: mouse.pressed && available ? 0.9 : 1.0

    Behavior on scale {
        NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
    }
    Behavior on color {
        ColorAnimation { duration: 100 }
    }

    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: btn.icon === "▶" ? 1 : 0
        text: btn.icon
        color: btn.accent !== "transparent" ? "#000000" : btn.foreground
        font.family: "Noto Sans Symbols 2"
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