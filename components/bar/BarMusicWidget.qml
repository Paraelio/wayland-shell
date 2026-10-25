import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Effects
import ".."
import "../../services"
import "../../services/Thumb.js" as Thumb

Rectangle {
    id: root

    property var player: null

    property int coverSize:  Theme.coverSize
    property int buttonSize: Theme.buttonSize
    property int cavaWidth:  Theme.cavaWidth
    property int cavaHeight: Theme.cavaHeight
    property int textMaxWidth: Math.round(220 * Theme.barScale)
    property int hPadding: Theme.pillHPadding
    property int vPadding: Theme.pillVPadding
    property int spacing:  Theme.pillSpacing

    readonly property color accent: colorExtractor.accent
    readonly property bool hasPlayer: player !== null
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool isPlaying: player?.isPlaying ?? false

    implicitWidth: contentRow.implicitWidth + hPadding * 2
    implicitHeight: Math.max(coverSize, buttonSize, cavaHeight) + vPadding * 2
    radius: implicitHeight / 2
    color: Theme.pill
    border.width: 1
    border.color: Theme.pillBorder

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.55
        shadowColor: Qt.rgba(0, 0, 0, 0.5)
        shadowVerticalOffset: 4
    }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: root.spacing
        z: 1

        Item {
            width: root.coverSize
            height: root.coverSize
            anchors.verticalCenter: parent.verticalCenter

            Image {
                anchors.fill: parent
                source: Thumb.hiRes(root.artUrl)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: root.artUrl.length > 0

                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: coverMask
                }
            }

            Rectangle {
                id: coverMask
                width: root.coverSize
                height: root.coverSize
                radius: Math.round(6 * Theme.barScale)
                visible: false
                layer.enabled: true
            }

            Rectangle {
                anchors.fill: parent
                radius: Math.round(6 * Theme.barScale)
                color: Theme.alpha(Theme.text, 0.08)
                visible: root.artUrl.length === 0
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: Math.min(implicitWidth, root.textMaxWidth)
                text: root.hasPlayer ? root.title : "Nenhum player ativo"
                color: Theme.text
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontLg
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: Math.min(implicitWidth, root.textMaxWidth)
                text: root.artist.length > 0 ? root.artist : " "
                color: Theme.alpha(Theme.subtext0, 0.55)
                font.family: "Noto Sans"
                font.pixelSize: Theme.fontSm
                elide: Text.ElideRight
            }
        }

        MiniCava {
            width: root.cavaWidth
            height: root.cavaHeight
            anchors.verticalCenter: parent.verticalCenter
            barColor: root.accent
            visible: root.isPlaying
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(4 * Theme.barScale)

            BarControlButton {
                size: root.buttonSize
                icon: Theme.glyphPrev
                foreground: Theme.text
                available: true
                onClicked: root.player?.previous()
            }

            BarControlButton {
                size: root.buttonSize
                icon: root.isPlaying ? Theme.glyphPause : Theme.glyphPlay
                foreground: Theme.text
                accent: root.accent
                available: root.hasPlayer
                onClicked: root.player?.togglePlaying()
            }

            BarControlButton {
                size: root.buttonSize
                icon: Theme.glyphNext
                foreground: Theme.text
                available: true
                onClicked: root.player?.next()
            }
        }
    }

    // MouseArea geral: scroll = volume, clique dir = next, clique meio = prev.
    // Fica por baixo dos botões (z menor), então cliques nos botões
    // continuam funcionando normalmente.
    MouseArea {
        anchors.fill: parent
        z: 0
        acceptedButtons: Qt.RightButton | Qt.MiddleButton | Qt.LeftButton
        cursorShape: Qt.PointingHandCursor

        onClicked: (mouse) => {
            if (!root.hasPlayer) return
            if (mouse.button === Qt.RightButton)
                root.player?.next()
            else if (mouse.button === Qt.MiddleButton)
                root.player?.previous()
            // LeftButton: delega para os botões internos (não faz nada aqui)
        }

        onWheel: (wheel) => {
            const delta = wheel.angleDelta.y > 0 ? "+5%" : "-5%"
            Quickshell.execDetached(["pactl", "set-sink-volume", "@DEFAULT_SINK@", delta])
        }
    }

    ColorExtractor {
        id: colorExtractor
        source: root.artUrl
    }
}