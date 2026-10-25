pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string stateDir: {
        
        const xdg = Quickshell.env("XDG_DATA_HOME")
        return (xdg && xdg.length > 0)
            ? xdg + "/quickmuse"
            : Quickshell.env("HOME") + "/.local/share/quickmuse"
    }
    readonly property string statePath: stateDir + "/last-played.json"

    property alias adapter: adapterObj

    Component.onCompleted: mkdirProc.running = true

    property Process mkdirProc: Process {
        running: false
        command: ["mkdir", "-p", root.stateDir]
        onExited: fileView.path = root.statePath
    }

    property FileView fileView: FileView {
        id: fileView
        path: "" 
        atomicWrites: true
        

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

    function update(title, artist, artUrl, position, length, wasPlaying) {
        adapter.title = title || ""
        adapter.artist = artist || ""
        adapter.artUrl = artUrl || ""
        adapter.position = position || 0
        adapter.length = length || 0
        adapter.wasPlaying = wasPlaying || false
        fileView.writeAdapter() 
    }

    function clear() {
        update("", "", "", 0, 0, false)
    }
}