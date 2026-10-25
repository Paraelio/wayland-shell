import QtQuick
import Quickshell
import Quickshell.Io
import "../services"

Row {
    id: bar

    property var player: null
    property string coverSource: ""

    property string ytmBin: "/home/reinhack/Projects/ytm-player/.venv/bin/ytm"
    property string ytmWindowClass: "com.reinhack.ytm"
    property string shuffleShortcutMod: "CTRL"
    property string shuffleShortcutKey: "S"

    readonly property bool hasPlayer: player !== null
    readonly property bool canPrevious: hasPlayer && (player.canGoPrevious || player.canControl)
    readonly property bool canNext: hasPlayer && (player.canGoNext || player.canControl)
    readonly property bool canShuffle: hasPlayer
    readonly property bool shuffleEnabled: ytmShuffleEnabled

    property bool ytmShuffleEnabled: false

    // Navegação por teclado (iniciada pelo Overlay):
    // 0=shuffle, 1=prev, 2=play/pause, 3=next, 4=fila
    property int focusedIndex: 2
    readonly property int buttonCount: 5

    readonly property color dominant: colorExtractor.dominant
    readonly property color accent: colorExtractor.accent
    readonly property color foreground: colorExtractor.foreground
    readonly property color backgroundStart: colorExtractor.backgroundStart
    readonly property color backgroundEnd: colorExtractor.backgroundEnd
    readonly property color contentColor: colorExtractor.contentColor
    readonly property color topContentColor: colorExtractor.topContentColor
    readonly property bool dominantIsLight: colorExtractor.isLight
    property color animatedContentColor: contentColor

    signal queueRequested()
    signal toast(string message)

    spacing: 16

    readonly property int sizeCorner: 58
    readonly property int sizePrevNext: 62
    readonly property int sizePlay: 68
    readonly property int rowHeight: sizePlay

    function moveFocus(delta: int): void {
        focusedIndex = ((focusedIndex + delta) % buttonCount + buttonCount) % buttonCount
    }

    function activateFocused(): void {
        switch (focusedIndex) {
            case 0: toggleShuffle(); break
            case 1: previous(); break
            case 2: playPause(); break
            case 3: next(); break
            case 4: queueRequested(); break
        }
    }

    Process {
        id: shuffleReadProc
        running: false
        command: [bar.ytmBin, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text || "{}")
                    if (typeof s.shuffle === "boolean")
                        bar.ytmShuffleEnabled = s.shuffle
                } catch (e) {}
            }
        }
    }

    Process {
        id: shuffleToggleProc
        running: false
        command: [
            "hyprctl", "dispatch", "sendshortcut",
            bar.shuffleShortcutMod + ", " + bar.shuffleShortcutKey
                + ", class:^(" + bar.ytmWindowClass + ")$"
        ]
        onExited: shuffleRefreshTimer.restart()
    }

    Timer {
        id: shuffleRefreshTimer
        interval: 400
        onTriggered: shuffleReadProc.running = true
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: shuffleReadProc.running = true
    }

    function playPause(): void {
        if (!player) return
        if (player.canTogglePlaying) player.togglePlaying()
        else if (player.isPlaying && player.canPause) player.pause()
        else if (!player.isPlaying && player.canPlay) player.play()
        else if (player.canControl) player.togglePlaying()
    }

    function next(): void     { player?.next() }
    function previous(): void { player?.previous() }

    function toggleShuffle(): void {
        if (!player) {
            toast("Nenhum player ativo")
            return
        }

        if (player.shuffleSupported === true && player.canControl) {
            player.shuffle = !player.shuffle
            toast(player.shuffle ? "Ordem aleatória ativada" : "Ordem aleatória desativada")
            return
        }

        shuffleToggleProc.running = true
        toast("Alternando ordem aleatória...")
    }

    Item {
        width: bar.sizeCorner
        height: bar.rowHeight

        ControlButton {
            anchors.centerIn: parent
            size: bar.sizeCorner
            accent: bar.accent
            foreground: bar.animatedContentColor
            available: bar.canShuffle
            checked: bar.shuffleEnabled
            focused: bar.focusedIndex === 0
            onClicked: { bar.focusedIndex = 0; bar.toggleShuffle() }

            ShuffleIcon {
                anchors.centerIn: parent
                width: Math.round(bar.sizeCorner * 0.42)
                height: width
                color: bar.shuffleEnabled ? bar.foreground : bar.animatedContentColor
            }
        }
    }

    Item {
        width: bar.sizePrevNext
        height: bar.rowHeight

        ControlButton {
            anchors.centerIn: parent
            size: bar.sizePrevNext
            icon: Theme.glyphPrev
            foreground: bar.animatedContentColor
            available: bar.canPrevious
            focused: bar.focusedIndex === 1
            onClicked: { bar.focusedIndex = 1; bar.previous() }
        }
    }

    Item {
        width: bar.sizePlay
        height: bar.rowHeight

        ControlButton {
            anchors.centerIn: parent
            size: bar.sizePlay
            icon: bar.player && bar.player.isPlaying ? Theme.glyphPause : Theme.glyphPlay
            iconSize: 30
            flat: false
            accent: bar.accent
            foreground: bar.foreground
            available: bar.hasPlayer
            focused: bar.focusedIndex === 2
            onClicked: { bar.focusedIndex = 2; bar.playPause() }
        }
    }

    Item {
        width: bar.sizePrevNext
        height: bar.rowHeight

        ControlButton {
            anchors.centerIn: parent
            size: bar.sizePrevNext
            icon: Theme.glyphNext
            foreground: bar.animatedContentColor
            available: bar.canNext
            focused: bar.focusedIndex === 3
            onClicked: { bar.focusedIndex = 3; bar.next() }
        }
    }

    Item {
        width: bar.sizeCorner
        height: bar.rowHeight

        ControlButton {
            anchors.centerIn: parent
            size: bar.sizeCorner
            icon: "☰"
            foreground: bar.animatedContentColor
            available: bar.hasPlayer
            focused: bar.focusedIndex === 4
            onClicked: { bar.focusedIndex = 4; bar.queueRequested() }
        }
    }

    ColorExtractor {
        id: colorExtractor
        source: bar.coverSource
    }
}