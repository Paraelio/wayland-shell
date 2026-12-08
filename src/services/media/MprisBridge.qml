pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../../services"

QtObject {
    id: bridge

    readonly property var players: Mpris.players ? Mpris.players.values : []

    // Prefer the player that is actually playing and has metadata. No
    // player-specific identity bonuses: any MPRIS player competes equally.
    readonly property var realPlayer: {
        let best = null
        let bestScore = -1

        for (let i = 0; i < players.length; ++i) {
            const p = players[i]
            if (!p)
                continue

            let score = 0
            if (p.playbackState === MprisPlaybackState.Playing) score += 100
            if (p.trackTitle && p.trackTitle.length > 0) score += 20
            if (p.trackArtist && p.trackArtist.length > 0) score += 5
            if (p.canControl) score += 5

            if (score > bestScore) {
                bestScore = score
                best = p
            }
        }
        return best
    }

    readonly property bool hasRealTrack: realPlayer !== null
        && realPlayer.trackTitle !== undefined
        && realPlayer.trackTitle !== null
        && realPlayer.trackTitle.length > 0

    readonly property bool hasRealPlayer: realPlayer !== null

    property QtObject fakePlayer: QtObject {
        property int playbackState: MprisPlaybackState.Paused
        property bool isPlaying: false

        property string trackTitle: LastPlayed.adapter.title
        property string trackArtist: LastPlayed.adapter.artist
        property string trackArtUrl: LastPlayed.adapter.artUrl
        property string trackAlbum: ""
        property string identity: "Last track"
        property string desktopEntry: ""
        property double position: LastPlayed.adapter.position
        property double length: LastPlayed.adapter.length

        property bool canControl: false
        property bool canGoNext: false
        property bool canGoPrevious: false
        property bool canTogglePlaying: false
        property bool canPlay: false
        property bool canPause: false
        property bool shuffleSupported: false
        property bool shuffle: false

        function togglePlaying() {}
        function play() {}
        function pause() {}
        function next() {}
        function previous() {}
    }

    readonly property var player: {
        if (hasRealTrack) return realPlayer
        if (LastPlayed.adapter.title.length > 0) return fakePlayer
        return realPlayer
    }

    readonly property bool hasPlayer: player !== null
    readonly property bool playing: player ? player.isPlaying : false

    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property string identity: player ? (player.identity || "") : ""
    readonly property string desktopEntry: player ? (player.desktopEntry || "") : ""

    readonly property double position: player ? (player.position || 0) : 0
    readonly property double length: player ? (player.length || 0) : 0

    readonly property bool canNext: realPlayer
                                    ? (realPlayer.canGoNext || realPlayer.canControl)
                                    : false
    readonly property bool canPrevious: realPlayer
                                        ? (realPlayer.canGoPrevious || realPlayer.canControl)
                                        : false
    readonly property bool canToggle: realPlayer
                                      ? (realPlayer.canTogglePlaying || realPlayer.canPlay
                                         || realPlayer.canPause || realPlayer.canControl)
                                      : false
    readonly property bool shuffleSupported: realPlayer
                                             ? realPlayer.shuffleSupported === true
                                             : false
    readonly property bool shuffleEnabled: realPlayer && shuffleSupported
                                           ? realPlayer.shuffle === true
                                           : false

    onRealPlayerChanged: {
        if (realPlayer)
            updateLastPlayed()
    }

    property Connections connections: Connections {
        target: bridge.realPlayer
        function onTrackTitleChanged() { if (bridge.realPlayer) bridge.updateLastPlayed() }
        function onTrackArtistChanged() { if (bridge.realPlayer) bridge.updateLastPlayed() }
        function onTrackArtUrlChanged() { if (bridge.realPlayer) bridge.updateLastPlayed() }
        function onPlaybackStateChanged() { if (bridge.realPlayer) bridge.updateLastPlayed() }
        function onPositionChanged() {
            if (bridge.realPlayer && bridge.realPlayer.isPlaying)
                bridge.updateLastPlayed()
        }
    }

    function updateLastPlayed(): void {
        if (!realPlayer)
            return
        if (!realPlayer.trackTitle || realPlayer.trackTitle.length === 0)
            return

        LastPlayed.update(
            realPlayer.trackTitle,
            realPlayer.trackArtist,
            realPlayer.trackArtUrl,
            realPlayer.position,
            realPlayer.length,
            realPlayer.isPlaying
        )
    }

    function togglePlay(): void {
        const p = realPlayer
        if (!p)
            return
        if (p.canTogglePlaying) p.togglePlaying()
        else if (p.isPlaying && p.canPause) p.pause()
        else if (!p.isPlaying && p.canPlay) p.play()
        else if (p.canControl) p.togglePlaying()
    }

    function next(): void {
        if (realPlayer)
            realPlayer.next()
    }

    function previous(): void {
        if (realPlayer)
            realPlayer.previous()
    }

    function toggleShuffle(): void {
        if (!realPlayer || !shuffleSupported || !realPlayer.canControl)
            return
        realPlayer.shuffle = !realPlayer.shuffle
    }
}
