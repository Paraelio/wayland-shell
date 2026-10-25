pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Io
import "../../services"
QtObject {
    id: bridge

    readonly property string ytmBin: Quickshell.env("HOME") + "/Projects/ytm-player/.venv/bin/ytm"
    readonly property string startScript: Quickshell.env("HOME") + "/.config/hypr/scripts/start_ytm.sh"
    readonly property string fallbackTerm: "ghostty"
    readonly property string fallbackClass: "com.reinhack.ytm"
    
    property bool _launching: false
    property int _resumeRetries: 0

    
    readonly property var realPlayer: {
        const list = Mpris.players.values
        if (!list || list.length === 0) return null

        let best = null
        let bestScore = -1

        for (let i = 0; i < list.length; ++i) {
            const p = list[i]
            if (!p) continue

            let score = 0
            const identity = ((p.identity || "") + " " + (p.desktopEntry || "")).toLowerCase()

            if (p.playbackState === MprisPlaybackState.Playing) score += 100
            if (identity.indexOf("youtube") !== -1 || identity.indexOf("mixtapes") !== -1
                    || identity.indexOf("ytm") !== -1) score += 60
            if (p.trackTitle) score += 10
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

        property bool canControl: true
        property bool canGoNext: false
        property bool canGoPrevious: false
        property bool canTogglePlaying: true
        property bool canPlay: true
        property bool canPause: true

        function togglePlaying() {}
        function next() {}
        function previous() {}
    }

    
    readonly property var player: {
        
        if (hasRealTrack) return realPlayer;
        
        
        if (LastPlayed.adapter.title.length > 0) return fakePlayer;
        
        
        return realPlayer; 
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

    readonly property bool canNext: player ? (player.canGoNext || player.canControl) : false
    readonly property bool canPrevious: player ? (player.canGoPrevious || player.canControl) : false
    readonly property bool canToggle: player ? (player.canTogglePlaying || player.canPlay
                                                || player.canPause || player.canControl) : false

    
    onRealPlayerChanged: {
        if (realPlayer) {
            _launching = false
            _resumeRetries = 0
            updateLastPlayed()
        }
    }

    property Connections connections: Connections {
        target: bridge.realPlayer
        function onTrackTitleChanged() { if (bridge.realPlayer) updateLastPlayed() }
        function onTrackArtistChanged() { if (bridge.realPlayer) updateLastPlayed() }
        function onTrackArtUrlChanged() { if (bridge.realPlayer) updateLastPlayed() }
        function onPlaybackStateChanged() { if (bridge.realPlayer) updateLastPlayed() }
        function onPositionChanged() {
            if (bridge.realPlayer && bridge.realPlayer.isPlaying) updateLastPlayed()
        }
    }

    function updateLastPlayed() {
        if (!realPlayer) return
        
        if (!realPlayer.trackTitle || realPlayer.trackTitle.length === 0) return

        LastPlayed.update(
            realPlayer.trackTitle,
            realPlayer.trackArtist,
            realPlayer.trackArtUrl,
            realPlayer.position,
            realPlayer.length,
            realPlayer.isPlaying
        )
    }

    
    function launchPlayer() {
        if (_launching) return
        _launching = true
        _resumeRetries = 0

        console.log("[MprisBridge] Abrindo ytm-player...")
        
        const cmd = "if [ -x \"" + startScript + "\" ]; then \"" + startScript + "\"; " +
                    "else " + fallbackTerm + " --class=" + fallbackClass + " -e \"" + ytmBin + "\"; fi"
        
        Quickshell.execDetached(["sh", "-c", cmd])
        resumeTimer.start()
    }

    property Timer resumeTimer: Timer {
        interval: 3000
        repeat: true
        onTriggered: {
            if (bridge.hasRealTrack) {
                running = false
                return
            }
            
            if (bridge._resumeRetries >= 4) {
                console.log("[MprisBridge] Timeout trying to resume session.")
                running = false
                bridge._launching = false
                return
            }

            bridge._resumeRetries++
            Quickshell.execDetached(["sh", "-c", bridge.ytmBin + " play 2>/dev/null"])
            console.log("Tocamos")
        }
    }

    
    function togglePlay(): void {
        
        
        if (realPlayer !== null && !hasRealTrack) {
            if (realPlayer.canPlay) realPlayer.play()
            else if (realPlayer.canTogglePlaying) realPlayer.togglePlaying()
            
            Quickshell.execDetached(["sh", "-c", bridge.ytmBin + " play 2>/dev/null"])
            return
        }

        
        if (realPlayer === null && LastPlayed.adapter.title.length > 0) {
            launchPlayer()
            return
        }

        
        if (realPlayer !== null) {
            const p = realPlayer
            if (p.canTogglePlaying) p.togglePlaying()
            else if (p.isPlaying && p.canPause) p.pause()
            else if (!p.isPlaying && p.canPlay) p.play()
            else if (p.canControl) p.togglePlaying()
        }
    }

    function next(): void {
        if (realPlayer !== null) realPlayer.next()
    }

    function previous(): void {
        if (realPlayer !== null) realPlayer.previous()
    }
}