import QtQuick
import Quickshell
import Quickshell.Services.Mpris

QtObject {
    id: bridge

    readonly property var players: Mpris.players.values

    readonly property var player: {
        const list = Mpris.players.values
        if (!list || list.length === 0)
            return null

        let best = null
        let bestScore = -1

        for (let i = 0; i < list.length; ++i) {
            const p = list[i]
            if (!p)
                continue

            let score = 0
            const identity = ((p.identity || "") + " " + (p.desktopEntry || "")).toLowerCase()

            if (p.playbackState === MprisPlaybackState.Playing)
                score += 100
            if (identity.indexOf("youtube") !== -1 || identity.indexOf("mixtapes") !== -1
                    || identity.indexOf("ytm") !== -1)
                score += 60
            if (p.trackTitle)
                score += 10
            if (p.canControl)
                score += 5

            if (score > bestScore) {
                bestScore = score
                best = p
            }
        }

        return best
    }

    readonly property bool hasPlayer: player !== null
    readonly property bool playing: player ? player.playbackState === MprisPlaybackState.Playing : false

    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property string identity: player ? (player.identity || "") : ""
    readonly property string desktopEntry: player ? (player.desktopEntry || "") : ""

    readonly property bool canNext: player ? (player.canGoNext || player.canControl) : false
    readonly property bool canPrevious: player ? (player.canGoPrevious || player.canControl) : false
    readonly property bool canToggle: player ? (player.canTogglePlaying || player.canPlay
                                                || player.canPause || player.canControl) : false

    function togglePlay(): void {
        if (!player)
            return

        if (player.canTogglePlaying) {
            player.togglePlaying()
        } else if (player.isPlaying && player.canPause) {
            player.pause()
        } else if (!player.isPlaying && player.canPlay) {
            player.play()
        } else if (player.canControl) {
            player.togglePlaying()
        }
    }

    function next(): void {
        if (player)
            player.next()
    }

    function previous(): void {
        if (player)
            player.previous()
    }
}
