pragma Singleton
import QtQuick
import Quickshell.Services.Pipewire

QtObject {
    id: root

    // Kept for API compatibility with the surfaces that used to poll.
    property bool active: false
    property bool idleInhibited: false
    readonly property bool idleRunning: true

    readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []

    // PwNodeAudio properties are only valid for objects bound by a tracker.
    readonly property var trackedNodes:
        nodes.filter(n => n && (n.isSink || n.isStream))
    property PwObjectTracker tracker: PwObjectTracker {
        objects: root.trackedNodes
    }

    readonly property var sinks: {
        const out = []
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i]
            if (!n || !n.isSink || n.isStream || !n.audio)
                continue
            out.push({
                index: n.id,
                name: n.name,
                description: n.description || n.nickname || n.name,
                state: n.ready ? "RUNNING" : ""
            })
        }
        out.sort((a, b) => a.description.localeCompare(b.description))
        return out
    }

    readonly property string defaultSinkName:
        Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : ""

    readonly property var apps: {
        const out = []
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i]
            if (!n || !n.isStream || !n.isSink || !n.audio)
                continue
            const props = n.properties || {}
            const name = props["application.name"]
                       || props["media.name"]
                       || props["application.process.binary"]
                       || n.description
                       || n.name
                       || ("App " + n.id)
            out.push({
                index: n.id,
                name: name,
                volume: Math.round((n.audio.volume || 0) * 100),
                muted: n.audio.muted === true
            })
        }
        out.sort((a, b) => a.name.localeCompare(b.name))
        return out
    }

    function nodeById(id) {
        for (let i = 0; i < nodes.length; i++) {
            if (nodes[i] && nodes[i].id === id)
                return nodes[i]
        }
        return null
    }

    // Native signals replace the old polling loops.
    function refreshSinks() {}
    function refreshApps() {}
    function refreshIdle() {}
    function refreshAll() {}

    function setDefaultSink(name) {
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i]
            if (n && n.isSink && n.name === name) {
                Pipewire.preferredDefaultAudioSink = n
                return
            }
        }
    }

    function setAppVolume(index, percent) {
        const n = nodeById(index)
        if (n && n.audio)
            n.audio.volume = Math.max(0, Math.min(100, percent)) / 100
    }

    function toggleAppMute(index) {
        const n = nodeById(index)
        if (n && n.audio)
            n.audio.muted = !n.audio.muted
    }

    // The actual IdleInhibitor lives in the always-present bar window.
    function toggleIdle() {
        root.idleInhibited = !root.idleInhibited
    }
}
