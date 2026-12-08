pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string stateDir: {
        const xdg = Quickshell.env("XDG_DATA_HOME")
        if (xdg && xdg.length > 0)
            return xdg + "/quickmuse"

        const home = Quickshell.env("HOME")
        return home ? home + "/.local/share/quickmuse" : ""
    }
    readonly property string statePath: stateDir.length > 0
                                         ? stateDir + "/last-played.json"
                                         : ""

    property alias adapter: adapterObj

    property bool _ready: false
    property bool _flushQueued: false
    property var _pending: null

    Component.onCompleted: {
        if (root.statePath.length === 0) {
            console.warn("[LastPlayed] cannot determine a state path")
            return
        }
        initProc.running = true
    }

    // Creates the state directory and an empty JSON document before FileView loads it,
    // so the first write never targets an empty path and the first load has a file.
    property Process initProc: Process {
        running: false
        command: ["sh", "-c",
            "mkdir -p -- \"$1\" && if [ ! -s \"$2\" ]; then printf '{}' > \"$2\"; fi",
            "quickmuse-state", root.stateDir, root.statePath]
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

    // Defer writes to the next event loop turn so they never overlap a FileView load.
    function scheduleFlush() {
        if (root._flushQueued)
            return

        root._flushQueued = true
        Qt.callLater(() => {
            root._flushQueued = false
            if (view.path.length > 0)
                view.writeAdapter()
        })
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
