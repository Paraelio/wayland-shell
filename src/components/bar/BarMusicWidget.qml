import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Effects
import "../overlay"
import "../../services"
import "../../services/Thumb.js" as Thumb

Rectangle {
    id: root

    property var player: null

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
                color: Theme.alpha(Theme.text, 0.08)
                visible: root.artUrl.length === 0
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: Math.min(implicitWidth, root.textMaxWidth)
                text: root.hasPlayer ? root.title : "No active player"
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
                available: MprisBridge.canPrevious
                onClicked: MprisBridge.previous()
            }

            BarControlButton {
                size: root.buttonSize
                icon: root.isPlaying ? Theme.glyphPause : Theme.glyphPlay
                foreground: Theme.text
                accent: root.accent
                available: MprisBridge.canToggle
                onClicked: MprisBridge.togglePlay() 
            }

            BarControlButton {
                size: root.buttonSize
                icon: Theme.glyphNext
                foreground: Theme.text
                available: MprisBridge.canNext
                onClicked: MprisBridge.next()
            }
        }
    }

    ColorExtractor {
        id: colorExtractor
        source: root.artUrl
    }
}