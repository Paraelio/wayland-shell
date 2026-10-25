import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick.Effects
import "services/Thumb.js" as Thumb
import "components"
import "services"

PanelWindow {
    id: overlay

    visible: false
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-overlay"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    readonly property url placeholder: Qt.resolvedUrl("assets/placeholder.png")
    readonly property real coverSize: Math.min(Math.min(width, height) * 0.34, 460)
    readonly property real ringGap: Math.max(8, Math.round(coverSize * 0.03))
    readonly property real ringBarLength: Math.max(36, Math.round(coverSize * 0.16))
    readonly property real coverStageSize: coverSize + 2 * (ringGap + ringBarLength)

    property color animatedBackgroundStart: controls.backgroundStart
    property color animatedBackgroundEnd: controls.backgroundEnd
    property color animatedContentColor: controls.contentColor
    property color animatedTopContentColor: controls.topContentColor

    Behavior on animatedBackgroundStart {
        ColorAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    Behavior on animatedBackgroundEnd {
        ColorAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    Behavior on animatedContentColor {
        ColorAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    Behavior on animatedTopContentColor {
        ColorAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    MprisBridge {
        id: bridge
    }

    LyricsService {
        id: lyrics
        player: bridge.player
        title: bridge.title
        artist: bridge.artist
        active: overlay.visible
    }

    readonly property var player: bridge.player

    function prepareShow(): void {
        const monitor = Hyprland.focusedMonitor
        if (monitor) {
            for (let i = 0; i < Quickshell.screens.length; ++i) {
                if (Quickshell.screens[i].name === monitor.name) {
                    screen = Quickshell.screens[i]
                    return
                }
            }
        }

        if (Quickshell.screens.length > 0)
            screen = Quickshell.screens[0]
    }

    function invokeNext(): void {
        controls.next()
    }

    function invokePrevious(): void {
        controls.previous()
    }

    function invokePlayPause(): void {
        controls.playPause()
    }

    function invokeShuffle(): void {
        controls.toggleShuffle()
    }

    function invokeQueue(): void {
        if (queuePopup.opened)
            queuePopup.close()
        else
            queuePopup.open()
    }

    function debugStatus(): string {
        return JSON.stringify({
            visible: overlay.visible,
            player: bridge.identity,
            title: bridge.title,
            artist: bridge.artist,
            artUrl: bridge.artUrl,
            playing: bridge.playing,
            accent: controls.accent.toString(),
            dominant: controls.dominant.toString(),
            dominantIsLight: controls.dominantIsLight,
            backgroundStart: controls.backgroundStart.toString(),
            backgroundEnd: controls.backgroundEnd.toString(),
            contentColor: controls.contentColor.toString(),
            shuffle: controls.shuffleEnabled,
            shuffleSupported: controls.canShuffle,
            cavaActive: cavaRing.active,
            cavaRunning: cavaRing.running,
            cavaFailed: cavaRing.failed,
            cavaFrames: cavaRing.frames,
            lyricLine: lyrics.currentLine,
            lyricsLoading: lyrics.loading,
            lyricsLines: lyrics.lines.length,
            lyricsError: lyrics.lastError
        })
    }

    onVisibleChanged: {
        if (!visible) {
            queuePopup.close()
            toast.message = ""
        } else {
            // Ao abrir, o foco do teclado começa no botão de play/pause.
            controls.focusedIndex = 2
        }
    }

    Item {
        id: content
        anchors.fill: parent
        focus: overlay.visible

        Keys.onEscapePressed: (event) => {
            if (queuePopup.opened) {
                queuePopup.close()
            } else {
                overlay.visible = false
            }
            event.accepted = true
        }

        Keys.onLeftPressed: (event) => {
            if (queuePopup.opened)
                return
            controls.moveFocus(-1)
            event.accepted = true
        }

        Keys.onRightPressed: (event) => {
            if (queuePopup.opened)
                return
            controls.moveFocus(1)
            event.accepted = true
        }

        Keys.onReturnPressed: (event) => {
            if (queuePopup.opened)
                return
            controls.activateFocused()
            event.accepted = true
        }

        Keys.onEnterPressed: (event) => {
            if (queuePopup.opened)
                return
            controls.activateFocused()
            event.accepted = true
        }
        Connections {
            target: queuePopup
            function onOpenedChanged() {
                if (!queuePopup.opened && overlay.visible)
                    content.forceActiveFocus()
            }
        }
        // Fallback opaco enquanto a capa carrega
        Rectangle {
            anchors.fill: parent
            color: "#0a0a11"
        }

        // Fonte invisível do blur
        Image {
            id: bgSource
            anchors.fill: parent
            source: Thumb.hiRes(bridge.artUrl)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        // Capa esticada + borrada
        MultiEffect {
            anchors.fill: parent
            source: bgSource
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.85
            visible: bridge.artUrl.toString().length > 0
        }

        // Escurece levemente para o conteúdo central ter contraste
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.35)
        }

        // Cabeçalho (reservado para futuros widgets à esquerda)
        Row {
            anchors {
                top: parent.top
                left: parent.left
                margins: 38
            }
            spacing: 12
        }

        // Conteúdo central
        Column {
            id: center

            width: Math.min(overlay.width * 0.62, 820)
            anchors.centerIn: parent
            spacing: 18

            Item {
                width: parent.width
                height: overlay.coverStageSize

                CavaRing {
                    id: cavaRing
                    anchors.centerIn: parent
                    width: overlay.coverStageSize
                    height: overlay.coverStageSize
                    innerRadius: overlay.coverSize / 2 + overlay.ringGap
                    maxBarLength: overlay.ringBarLength
                    active: overlay.visible
                    barColor: controls.accent
                    messageColor: Qt.rgba(overlay.animatedContentColor.r,
                                          overlay.animatedContentColor.g,
                                          overlay.animatedContentColor.b, 0.55)
                }

                CoverArt {
                    anchors.centerIn: parent
                    width: overlay.coverSize
                    height: overlay.coverSize
                    source: Thumb.hiRes(bridge.artUrl)
                    fallback: overlay.placeholder
                    circular: true
                }
            }

            Column {
                width: parent.width
                spacing: 5

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: bridge.title.length > 0
                          ? bridge.title
                          : (bridge.hasPlayer ? "Faixa sem título" : "Nenhum player ativo")
                    color: "#ffffff"
                    style: Text.Outline
                    styleColor: "#000000"
                    font.family: "Noto Sans"
                    font.pixelSize: 32
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: bridge.artist.length > 0
                          ? bridge.artist
                          : (bridge.hasPlayer
                             ? bridge.identity
                             : "Inicie o YouTube Music ou outro player MPRIS")
                    color: "#ffffff"
                    style: Text.Outline
                    styleColor: "#000000"
                    font.family: "Noto Sans"
                    font.pixelSize: 19
                    elide: Text.ElideRight
                }
            }

            Item {
                width: parent.width
                height: 30

                Text {
                    anchors.centerIn: parent
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: lyrics.currentLine
                    color: Qt.rgba(overlay.animatedContentColor.r,
                                   overlay.animatedContentColor.g,
                                   overlay.animatedContentColor.b, 0.68)
                    font.family: "Noto Sans"
                    font.pixelSize: 18
                    font.italic: true
                    elide: Text.ElideRight
                    opacity: text.length > 0 ? 1 : 0
                    
                    style: Text.Outline
                    styleColor: controls.accent

                    Behavior on opacity {
                        NumberAnimation { duration: 160 }
                    }
                
                }
            }

            Item {
                width: parent.width
                height: controlsPill.height

                Rectangle {
                    id: controlsPill
                    anchors.centerIn: parent
                    width: controls.implicitWidth + 56
                    height: controls.implicitHeight + 20
                    radius: height / 2
                    color: Qt.rgba(0.04, 0.04, 0.06, 0.62)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.10)

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.6
                        shadowColor: Qt.rgba(0, 0, 0, 0.45)
                        shadowVerticalOffset: 6
                    }

                    ControlBar {
                        id: controls
                        anchors.centerIn: parent
                        player: overlay.player
                        coverSource: bridge.artUrl
                        animatedContentColor: "#ffffff"

                        onQueueRequested: queuePopup.opened ? queuePopup.close() : queuePopup.open()
                        onToast: message => toast.show(message)
                    }
                }
            }
        }

        // Fecha o popup de fila ao clicar fora dele.
        MouseArea {
            anchors.fill: parent
            z: 20
            enabled: queuePopup.opened
            visible: enabled
            onClicked: queuePopup.close()
        }

        QueuePopup {
            id: queuePopup
            anchors.centerIn: parent
            player: overlay.player
            accent: controls.accent
        }

        Rectangle {
            id: toast

            property string message: ""

            function show(text): void {
                message = text
                toastTimer.restart()
            }

            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: 42
            }
            width: Math.min(parent.width - 90, toastLabel.implicitWidth + 44)
            height: 42
            radius: 21
            color: Qt.rgba(0.035, 0.035, 0.055, 0.94)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)
            opacity: message.length > 0 ? 1 : 0
            visible: opacity > 0.01
            z: 40

            Behavior on opacity {
                NumberAnimation { duration: 180 }
            }

            Timer {
                id: toastTimer
                interval: 3800
                onTriggered: toast.message = ""
            }

            Text {
                id: toastLabel
                anchors.centerIn: parent
                width: parent.width - 44
                horizontalAlignment: Text.AlignHCenter
                text: toast.message
                color: Qt.rgba(1, 1, 1, 0.9)
                font.pixelSize: 13
                elide: Text.ElideRight
            }
        }
    }
}