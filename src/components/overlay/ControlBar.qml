import "../../services"
import QtQuick

Row {
    id: bar

    property var player: null
    property string coverSource: ""
    readonly property bool hasPlayer: player !== null
    readonly property bool canPrevious: hasPlayer && (player.canGoPrevious || player.canControl)
    readonly property bool canNext: hasPlayer && (player.canGoNext || player.canControl)
    readonly property bool canShuffle: hasPlayer && MprisBridge.shuffleSupported
    readonly property bool shuffleEnabled: MprisBridge.shuffleEnabled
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
    readonly property int sizeCorner: 58
    readonly property int sizePrevNext: 62
    readonly property int sizePlay: 68
    readonly property int rowHeight: sizePlay

    signal queueRequested()
    signal toast(string message)

    function moveFocus(delta: int) {
        focusedIndex = ((focusedIndex + delta) % buttonCount + buttonCount) % buttonCount;
    }

    function activateFocused() {
        switch (focusedIndex) {
        case 0:
            toggleShuffle();
            break;
        case 1:
            previous();
            break;
        case 2:
            playPause();
            break;
        case 3:
            next();
            break;
        case 4:
            queueRequested();
            break;
        }
    }

    function playPause() {
        MprisBridge.togglePlay();
    }

    function next() {
        MprisBridge.next();
    }

    function previous() {
        MprisBridge.previous();
    }

    function toggleShuffle() {
        if (!player) {
            toast("No active player");
            return ;
        }
        if (!MprisBridge.shuffleSupported) {
            toast("Shuffle is not supported by this player");
            return ;
        }
        const next = !MprisBridge.shuffleEnabled;
        MprisBridge.toggleShuffle();
        toast(next ? "Shuffle enabled" : "Shuffle disabled");
    }

    spacing: 16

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
            onClicked: {
                bar.focusedIndex = 0;
                bar.toggleShuffle();
            }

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
            onClicked: {
                bar.focusedIndex = 1;
                bar.previous();
            }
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
            onClicked: {
                bar.focusedIndex = 2;
                bar.playPause();
            }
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
            onClicked: {
                bar.focusedIndex = 3;
                bar.next();
            }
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
            onClicked: {
                bar.focusedIndex = 4;
                bar.queueRequested();
            }
        }

    }

    ColorExtractor {
        id: colorExtractor

        source: bar.coverSource
    }

}
