import "../../services"
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root

    property var player: null
    property color accent: "#ffffff"
    property bool opened: false

    function open() {
        opened = true;
    }

    function close() {
        opened = false;
    }

    function toggle() {
        opened = !opened;
    }

    width: 520
    height: 260
    radius: 22
    color: "#141420"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)
    opacity: opened ? 1 : 0
    scale: opened ? 1 : 0.96
    visible: opened || opacity > 0.01
    z: 30
    Keys.onEscapePressed: (event) => {
        close();
        event.accepted = true;
    }
    focus: opened
    enabled: opened
    onOpenedChanged: {
        if (opened)
            forceActiveFocus();

    }

    Rectangle {
        width: 56
        height: 3
        radius: 1.5
        color: root.accent
        opacity: 0.85

        anchors {
            top: parent.top
            topMargin: 10
            horizontalCenter: parent.horizontalCenter
        }

    }

    Column {
        topPadding: 12
        spacing: 10

        anchors {
            fill: parent
            margins: 26
        }

        Text {
            text: "Playback Queue"
            color: "#ffffff"
            font.family: "Noto Sans"
            font.pixelSize: 21
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: root.player && root.player.trackTitle ? root.player.trackTitle + (root.player.trackArtist ? " — " + root.player.trackArtist : "") : "No active player"
            color: Qt.rgba(1, 1, 1, 0.55)
            font.family: "Noto Sans"
            font.pixelSize: 13
            elide: Text.ElideRight
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.09)
        }

        Text {
            width: parent.width
            text: "Queue browsing is not supported by the MPRIS interface of this player."
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: "Noto Sans"
            font.pixelSize: 14
            wrapMode: Text.WordWrap
        }

        Text {
            width: parent.width
            text: "Playback controls and metadata remain available in the overlay."
            color: Qt.rgba(1, 1, 1, 0.4)
            font.family: "Noto Sans"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

    }

    Rectangle {
        width: 30
        height: 30
        radius: 15
        color: closeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.05)

        anchors {
            right: parent.right
            top: parent.top
            margins: 20
        }

        Text {
            anchors.centerIn: parent
            text: "✕"
            color: "#ffffff"
            font.family: "Noto Sans Symbols 2"
            font.pixelSize: 13
        }

        MouseArea {
            id: closeMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.close()
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }

    }

}
