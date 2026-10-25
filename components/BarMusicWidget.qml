import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Effects
import "../services"
import "../services/Thumb.js" as Thumb

Rectangle {
    id: root

    property var player: null
    property color foreground: "#ffffff"

    property int coverSize: 38
    property int buttonSize: 32
    property int cavaWidth: 60
    property int cavaHeight: 24
    property int textMaxWidth: 220
    property int hPadding: 16
    property int vPadding: 10
    property int spacing: 12

    readonly property color accent: colorExtractor.accent
    readonly property bool hasPlayer: player !== null
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool isPlaying: player?.isPlaying ?? false

    implicitWidth: contentRow.implicitWidth + hPadding * 2
    implicitHeight: Math.max(coverSize, buttonSize, cavaHeight) + vPadding * 2
    radius: implicitHeight / 2
    color: Qt.rgba(0.06, 0.06, 0.08, 0.88)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.10)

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
                radius: 6
                visible: false
                layer.enabled: true
            }

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: Qt.rgba(1, 1, 1, 0.08)
                visible: root.artUrl.length === 0
            }
        }

        // ===== Título / Artista =====
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: Math.min(implicitWidth, root.textMaxWidth)
                text: root.hasPlayer ? root.title : "Nenhum player ativo"
                color: root.foreground
                font.family: "Noto Sans"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: Math.min(implicitWidth, root.textMaxWidth)
                text: root.artist.length > 0 ? root.artist : " "
                color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.55)
                font.family: "Noto Sans"
                font.pixelSize: 11
                elide: Text.ElideRight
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
            spacing: 4

            BarControlButton {
                size: root.buttonSize
                icon: "⏮"
                foreground: root.foreground
                available: true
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
                available: true
                onClicked: root.player?.next()
            }
        }
    }

    ColorExtractor {
        id: colorExtractor
        source: root.artUrl
    }
}