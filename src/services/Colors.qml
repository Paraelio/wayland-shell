pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/palette.js" as PaletteLib
import "."

QtObject {
    id: root

    // The shipped palette below is the default. An explicitly configured
    // palette wins; otherwise pywal's palette is picked up when it exists.
    // Any JSON with the same shape works, so pywal is optional, not required.
    readonly property string pywalPath:
        Quickshell.env("HOME") + "/.cache/wal/colors.json"
    readonly property string path: Config.theme.externalPalettePath.length > 0
                                     ? Config.expandPath(Config.theme.externalPalettePath)
                                     : pywalPath

    // Only a complete, valid palette replaces the previous one. A file that is
    // momentarily empty or half-written therefore never drops the UI to the
    // fallback colours.
    property var _palette: ({})
    property string _paletteKey: ""

    // Palette ownership. A wallpaper command owns the shared palette file while
    // it runs: watcher updates are ignored until that command finishes so a
    // late write for an obsolete wallpaper cannot be published. The generation
    // id is a convenience, not a proof: external writers share the file, so the
    // content of the file is also checked before it is adopted.
    property int _activeGeneration: 0
    property var _pendingDecision: null
    property string _rejectedKey: ""
    property int _pendingRetries: 0

    readonly property bool _traceEnabled:
        Quickshell.env("QUICKMUSE_WALLPAPER_TRACE") === "1"

    function resetPalette() {
        _paletteKey = ""
        _palette = ({})
        _activeGeneration = 0
        _pendingDecision = null
        _rejectedKey = ""
        _pendingRetries = 0
        settleTimer.stop()
    }

    // External palette writers (pywal, theme scripts) can create the file
    // after startup, when a watched FileView has nothing to watch yet.
    function refresh() {
        root.file.reload()
    }

    function beginGeneration(id) {
        if (id <= 0)
            return
        _activeGeneration = id
        _pendingDecision = null
        _pendingRetries = 0
        settleTimer.stop()
    }

    function completeGeneration(id, ok) {
        if (id <= 0 || id !== _activeGeneration)
            return
        _activeGeneration = 0
        _pendingDecision = ({ "ok": ok === true })
        _pendingRetries = 0
        // Re-read after the writer exited instead of trusting a notification
        // that may have been queued before the last write.
        root.file.reload()
        settleTimer.restart()
    }

    // Drop a palette that was produced for a wallpaper the surface could not
    // display, so it never reaches the theme.
    function rejectPending() {
        if (_pendingDecision === null)
            return
        const parsed = PaletteLib.parseExternalPalette(root.file.text())
        _rejectedKey = parsed ? JSON.stringify(parsed) : ""
        _pendingDecision = null
        settleTimer.stop()
    }

    function consume(raw) {
        const parsed = PaletteLib.parseExternalPalette(raw)
        if (!parsed) {
            // A palette writer may still be flushing the file. Keep a pending
            // adoption alive and retry briefly; otherwise keep the last good
            // palette and wait for the next file change.
            if (_pendingDecision !== null && _pendingRetries < 5) {
                _pendingRetries++
                reloadTimer.restart()
            }
            return
        }

        const key = JSON.stringify(parsed)
        if (_activeGeneration !== 0)
            return

        if (_pendingDecision !== null) {
            const ok = _pendingDecision.ok
            _pendingDecision = null
            settleTimer.stop()
            if (!ok) {
                // Reject this content until an external writer changes it, so
                // a stale command cannot leak in through the file watcher.
                _rejectedKey = key
                return
            }
            _rejectedKey = ""
            publish(parsed, key)
            return
        }

        if (key === _rejectedKey)
            return
        if (key === _paletteKey)
            return
        publish(parsed, key)
    }

    signal paletteChanged()

    function publish(parsed, key) {
        _paletteKey = key
        _palette = parsed
        if (_traceEnabled)
            console.debug("[Colors]", JSON.stringify({
                "event": "palette-valid",
                "t": Date.now()
            }))
        paletteChanged()
    }

    property FileView file: FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onPathChanged: root.resetPalette()
        onLoaded: root.consume(text())
        onTextChanged: root.consume(text())
        // Editors and palette writers often replace the file in several
        // steps; coalesce the notifications into one reload.
        onFileChanged: root.reloadTimer.restart()
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[Colors] palette load failed", FileViewError.toString(error))
        }
    }

    property Timer reloadTimer: Timer {
        interval: 120
        onTriggered: root.file.reload()
    }

    // Bounds how long a finished command may wait for a complete palette file.
    // Without this, a writer that never finishes would keep the watcher gated
    // forever and block later external palette changes.
    property Timer settleTimer: Timer {
        interval: 2000
        onTriggered: {
            if (root._pendingDecision === null)
                return
            root.consume(root.file.text())
            if (root._pendingDecision === null)
                return
            const parsed = PaletteLib.parseExternalPalette(root.file.text())
            root._rejectedKey = parsed ? JSON.stringify(parsed) : ""
            root._pendingDecision = null
        }
    }

    readonly property var special: _palette.special ?? ({})
    readonly property var colors: _palette.colors ?? ({})

    readonly property color background: special.background ?? "#1e1e2e"
    readonly property color foreground: special.foreground ?? "#cdd6f4"
    readonly property color cursor: special.cursor ?? "#f5e0dc"

    readonly property color color0:  colors.color0  ?? "#45475a"
    readonly property color color1:  colors.color1  ?? "#f38ba8"
    readonly property color color2:  colors.color2  ?? "#a6e3a1"
    readonly property color color3:  colors.color3  ?? "#f9e2af"
    readonly property color color4:  colors.color4  ?? "#89b4fa"
    readonly property color color5:  colors.color5  ?? "#f5c2e7"
    readonly property color color6:  colors.color6  ?? "#94e2d5"
    readonly property color color7:  colors.color7  ?? "#bac2de"
    readonly property color color8:  colors.color8  ?? "#585b70"
    readonly property color color9:  colors.color9  ?? "#f38ba8"
    readonly property color color10: colors.color10 ?? "#a6e3a1"
    readonly property color color11: colors.color11 ?? "#f9e2af"
    readonly property color color12: colors.color12 ?? "#89b4fa"
    readonly property color color13: colors.color13 ?? "#f5c2e7"
    readonly property color color14: colors.color14 ?? "#94e2d5"
    readonly property color color15: colors.color15 ?? "#bac2de"
}
