import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Effects
import "../services"
import "../services/Thumb.js" as Thumb

Row {
    id: root

    property var player: null
    property color foreground: "#ffffff"

    // Tamanhos — ajuste conforme a altura da sua barra
    property int coverSize: 22
    property int buttonSize: 26
    property int cavaWidth: 60
    property int cavaHeight: 18
    property int textMaxWidth: 140
    property int groupSpacing: 10

    readonly property color accent: colorExtractor.accent
    readonly property bool hasPlayer: player !== null
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool isPlaying: player?.isPlaying ?? false

    spacing: groupSpacing

    // ===== Capa =====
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
            radius: 4
            visible: false
            layer.enabled: true
        }
    }

    // ===== Título / Artista =====
    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Text {
            width: Math.min(implicitWidth, root.textMaxWidth)
            text: root.hasPlayer ? root.title : "Nenhum player ativo"
            color: root.foreground
            font.family: "Noto Sans"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Text {
            width: Math.min(implicitWidth, root.textMaxWidth)
            text: root.artist
            color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.55)
            font.family: "Noto Sans"
            font.pixelSize: 9
            elide: Text.ElideRight
            visible: text.length > 0
        }
    }

    // ===== Mini CAVA =====
    MiniCava {
        width: root.cavaWidth
        height: root.cavaHeight
        anchors.verticalCenter: parent.verticalCenter
        barColor: root.accent
        visible: root.isPlaying
    }

    // ===== Controles =====
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        BarControlButton {
            size: root.buttonSize
            icon: "⏮"
            foreground: root.foreground
            available: root.hasPlayer && (root.player?.canGoPrevious ?? false)
            onClicked: root.player?.previous()
        }

        BarControlButton {
            size: root.buttonSize
            icon: root.isPlaying ? "⏸" : "▶"
            foreground: root.foreground
            accent: root.accent
            available: root.hasPlayer
            onClicked: root.player?.togglePlaying()
        }

        BarControlButton {
            size: root.buttonSize
            icon: "⏭"
            foreground: root.foreground
            available: root.hasPlayer && (root.player?.canGoNext ?? false)
            onClicked: root.player?.next()
        }
    }

    // ===== Extração de cor =====
    ColorExtractor {
        id: colorExtractor
        source: root.artUrl
    }
}