pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    readonly property string stateDir: Config.paths.stateDir
    readonly property string statePath: stateDir.length > 0
                                         ? stateDir + "/last-played.json"
                                         : ""

    property alias adapter: adapterObj

    property bool _ready: false
    property bool _flushQueued: false
    property var _pending: null
    property bool _initStarted: false

    function startInit() {
        if (_initStarted)
            return
        _initStarted = true
        if (root.statePath.length === 0) {
            console.warn("[LastPlayed] cannot determine a state path")
            return
        }
        initProc.running = true
    }

    Component.onCompleted: {
        if (Config.migrationFinished)
            startInit()
    }

    property Connections migrationWait: Connections {
        target: Config

        function onMigrationFinishedChanged() {
            if (Config.migrationFinished)
                root.startInit()
        }
    }

    // Creates the state directory and an empty JSON document before FileView loads it,
    // so the first write never targets an empty path and the first load has a file.
    property Process initProc: Process {
        running: false
        command: ["sh", "-c",
            "mkdir -p -- \"$1\" && if [ ! -s \"$2\" ]; then printf '{}' > \"$2\"; fi",
            "paraelio-shell-state", root.stateDir, root.statePath]
        onExited: (code) => {
            if (code !== 0) {
                console.warn("[LastPlayed] failed to prepare state at", root.statePath)
                return
            }
            view.path = root.statePath
        }
    }

    property FileView store: FileView {
        id: view
        path: ""
        atomicWrites: true

        onLoaded: root.markReady()
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound) {
                console.warn("[LastPlayed] failed to load", root.statePath,
                             FileViewError.toString(error))
            }
            root.markReady()
        }

        JsonAdapter {
            id: adapterObj
            property string title: ""
            property string artist: ""
            property string artUrl: ""
            property double position: 0
            property double length: 0
            property bool wasPlaying: false
        }
    }

    function applyState(state) {
        adapter.title = state.title
        adapter.artist = state.artist
        adapter.artUrl = state.artUrl
        adapter.position = state.position
        adapter.length = state.length
        adapter.wasPlaying = state.wasPlaying
    }

    // Coalesce position updates into at most one write per second.
    property Timer flushTimer: Timer {
        interval: 1000
        onTriggered: {
            root._flushQueued = false
            if (view.path.length > 0)
                view.writeAdapter()
        }
    }

    function scheduleFlush() {
        if (root._flushQueued)
            return

        root._flushQueued = true
        flushTimer.restart()
    }

    Component.onDestruction: {
        if (view.path.length > 0)
            view.writeAdapter()
    }

    function markReady() {
        root._ready = true
        if (root._pending !== null) {
            root.applyState(root._pending)
            root._pending = null
        }
        root.scheduleFlush()
    }

    function update(title, artist, artUrl, position, length, wasPlaying) {
        const state = {
            "title": title || "",
            "artist": artist || "",
            "artUrl": artUrl || "",
            "position": position || 0,
            "length": length || 0,
            "wasPlaying": wasPlaying || false
        }

        root.applyState(state)
        if (!root._ready) {
            root._pending = state
            return
        }

        root.scheduleFlush()
    }

    function clear() {
        update("", "", "", 0, 0, false)
    }
}
