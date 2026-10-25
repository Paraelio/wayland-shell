import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Effects
import "../services/Thumb.js" as Thumb
Rectangle {
    id: root

    property var player: null
    property color accent: "#ffffff"
    property bool opened: false

    property string ytmBin: "/home/reinhack/Projects/ytm-player/.venv/bin/ytm"

    property var queueItems: []
    property int currentIndex: -1
    property string currentVideoId: ""
    property string sourceName: ""
    property string _queueSignature: ""

    property int selectedIndex: -1
    property bool userNavigated: false

    focus: opened
    enabled: opened

    function open(): void  { opened = true; refresh() }
    function close(): void { opened = false }
    function toggle(): void { opened = !opened; if (opened) refresh() }

    function refresh(): void {
        if (!queueQuery.running) queueQuery.running = true
        if (!statusQuery.running) statusQuery.running = true
    }

    function applyCurrentVideoId(): void {
        if (!root.currentVideoId || root.queueItems.length === 0) return
        const idx = root.queueItems.findIndex(
            i => (i.video_id || i.videoId) === root.currentVideoId
        )
        if (idx >= 0 && idx !== root.currentIndex)
            root.currentIndex = idx
    }

    function formatDuration(secs) {
        if (typeof secs !== "number" || secs <= 0) return ""
        const m = Math.floor(secs / 60)
        const s = Math.floor(secs % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    function activate(): void {
        const index = root.selectedIndex
        console.log("[queue] activate: selected=" + index
                    + " current=" + root.currentIndex
                    + " count=" + root.queueItems.length)
        if (index < 0 || index >= root.queueItems.length) {
            console.log("[queue] activate: index out of range, aborting")
            return
        }
        playTrackProc.command = [root.ytmBin, "play-index", index.toString()]
        playTrackProc.running = true
    }

    function moveSelection(delta): void {
        if (root.queueItems.length === 0) return
        if (root.selectedIndex < 0) {
            root.selectedIndex = 0
        } else {
            root.selectedIndex = Math.max(
                0,
                Math.min(root.queueItems.length - 1, root.selectedIndex + delta)
            )
        }
        root.userNavigated = true
        queueList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
    }

    width: 520
    height: 520
    radius: 22
    color: "#141420"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.14)
    opacity: opened ? 1 : 0
    scale: opened ? 1 : 0.96
    visible: opened || opacity > 0.01
    z: 30

    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on scale   { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    onOpenedChanged: {
        if (opened) {
            userNavigated = false
            selectedIndex = currentIndex >= 0
                            ? currentIndex
                            : (queueItems.length > 0 ? 0 : -1)
            forceActiveFocus()
            if (selectedIndex >= 0)
                queueList.positionViewAtIndex(selectedIndex, ListView.Center)
        }
    }

    onCurrentIndexChanged: {
        if (opened && currentIndex >= 0 && !userNavigated) {
            selectedIndex = currentIndex
            queueList.positionViewAtIndex(currentIndex, ListView.Center)
        }
    }

    Keys.onUpPressed:   (event) => { moveSelection(-1); event.accepted = true }
    Keys.onDownPressed: (event) => { moveSelection(1);  event.accepted = true }
    Keys.onReturnPressed: (event) => { activate(); event.accepted = true }
    Keys.onEnterPressed:  (event) => { activate(); event.accepted = true }
    Keys.onEscapePressed: (event) => { close(); event.accepted = true }

    // Fila: lista de tracks + fallback de current_index
    Process {
        id: queueQuery
        running: false
        command: [root.ytmBin, "queue"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text || "{}")
                    const items = Array.isArray(data)
                                  ? data
                                  : (data.tracks || data.items || data.queue || [])
                    const sig = items.length + ":"
                              + items.map(i => i.video_id || i.videoId || i.id || "").join(",")
                    if (sig !== root._queueSignature) {
                        root._queueSignature = sig
                        root.queueItems = items
                        root.applyCurrentVideoId()
                    }
                    // Fallback inicial (antes do status chegar)
                    if (!root.currentVideoId
                        && typeof data.current_index === "number"
                        && data.current_index >= 0
                        && data.current_index !== root.currentIndex) {
                        root.currentIndex = data.current_index
                    }
                    const src = data.source_name || data.sourceName
                             || data.source || data.title || ""
                    if (src && src !== root.sourceName)
                        root.sourceName = src
                } catch (e) {
                    console.log("[queue parse] falhou:", e)
                }
            }
        }
    }

    // Fonte primária do currentIndex: video_id da faixa atual via status
    Process {
        id: statusQuery
        running: false
        command: [root.ytmBin, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text || "{}")
                    // Status do ytm-player: { track: { video_id, ... }, ... }
                    const vid = (s.track && (s.track.video_id || s.track.videoId))
                             || s.video_id
                             || s.videoId
                             || s.current_video_id
                    if (vid && vid !== root.currentVideoId) {
                        root.currentVideoId = vid
                        root.applyCurrentVideoId()
                    }
                } catch (e) {
                    console.log("[status parse] falhou:", e)
                }
            }
        }
    }

    Process {
        id: playTrackProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: console.log("[queue] play-index stdout: " + text)
        }
        stderr: StdioCollector {
            onStreamFinished: console.log("[queue] play-index stderr: " + text)
        }
        onExited: (code) => {
            console.log("[queue] play-index exit code: " + code)
            // Delay pequeno: o servidor leva ~50-100ms pra atualizar o status
            postPlayRefresh.restart()
        }
    }

    Timer {
        id: postPlayRefresh
        interval: 250
        onTriggered: root.refresh()
    }

    Timer {
        interval: 2000
        running: root.opened
        repeat: true
        onTriggered: root.refresh()
    }

    Rectangle {
        anchors {
            top: parent.top
            topMargin: 10
            horizontalCenter: parent.horizontalCenter
        }
        width: 56
        height: 3
        radius: 1.5
        color: root.accent
        opacity: 0.85
    }

    Item {
        id: header
        anchors {
            top: parent.top
            topMargin: 24
            left: parent.left
            right: parent.right
            margins: 24
        }
        height: 40

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: "Fila de reprodução"
                color: "#ffffff"
                font.family: "Noto Sans"
                font.pixelSize: 21
                font.weight: Font.DemiBold
            }

            Text {
                text: root.sourceName.length > 0
                      ? root.sourceName
                      : (root.queueItems.length > 0
                         ? root.queueItems.length + " faixas"
                         : "")
                color: Qt.rgba(1, 1, 1, 0.4)
                font.family: "Noto Sans"
                font.pixelSize: 12
                elide: Text.ElideRight
                width: 300
            }
        }

        Rectangle {
            id: closeButton
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            width: 32
            height: 32
            radius: 16
            color: closeMouse.containsMouse
                   ? Qt.rgba(1, 1, 1, 0.14)
                   : Qt.rgba(1, 1, 1, 0.05)

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: "#ffffff"
                font.family: "Noto Sans Symbols 2"
                font.pixelSize: 14
            }

            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.close()
            }
        }
    }

    Rectangle {
        id: headerSeparator
        anchors {
            top: header.bottom
            topMargin: 14
            left: parent.left
            right: parent.right
            margins: 24
        }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.09)
    }

    ListView {
        id: queueList
        anchors {
            top: headerSeparator.bottom
            topMargin: 12
            bottom: footerSeparator.top
            bottomMargin: 12
            left: parent.left
            right: parent.right
            margins: 18
        }
        clip: true
        spacing: 4
        model: root.queueItems
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 400

        delegate: Rectangle {
            required property var modelData
            required property int index

            readonly property bool isCurrent: index === root.currentIndex
            readonly property bool isPast: index < root.currentIndex
            readonly property bool isSelected: index === root.selectedIndex

            readonly property string _title: modelData.title || ""
            readonly property string _artist: {
                if (typeof modelData.artist === "string" && modelData.artist.length > 0)
                    return modelData.artist
                const a = modelData.artists
                if (Array.isArray(a))
                    return a.map(x => typeof x === "string" ? x : (x.name || x.text || "")).join(", ")
                return ""
            }
            readonly property string _duration: root.formatDuration(modelData.duration)
            readonly property string _thumb: Thumb.hiRes(
                modelData.thumbnail_url
                || modelData.thumbnail
                || modelData.thumbnailUrl
                || ""
            )

            width: queueList.width
            height: 56
            radius: 10
            color: isCurrent
                   ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22)
                   : (isSelected
                      ? Qt.rgba(1, 1, 1, 0.12)
                      : (itemMouse.containsMouse
                         ? Qt.rgba(1, 1, 1, 0.09)
                         : Qt.rgba(1, 1, 1, 0.04)))
            opacity: isPast ? 0.42 : 1.0
            border.width: isSelected ? 1.5 : 0
            border.color: root.accent

            Behavior on color { ColorAnimation { duration: 100 } }
            Behavior on border.width { NumberAnimation { duration: 90 } }

            Row {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 10

                Image {
                    width: 40
                    height: 40
                    anchors.verticalCenter: parent.verticalCenter
                    source: _thumb
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: source.toString().length > 0
                }

                Rectangle {
                    width: 3
                    height: 24
                    radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.accent
                    visible: isCurrent
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40 - 10 - 3 - 10 - 16
                    spacing: 2

                    Text {
                        width: parent.width
                        text: _title
                        color: isCurrent ? root.accent : "#ffffff"
                        font.family: "Noto Sans"
                        font.pixelSize: 14
                        font.weight: isCurrent ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: _artist + (_duration ? " · " + _duration : "")
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.family: "Noto Sans"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }

            MouseArea {
                id: itemMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectedIndex = index
                    root.userNavigated = true
                    root.activate()
                }
            }
        }
    }

    Rectangle {
        id: footerSeparator
        anchors {
            bottom: footer.top
            bottomMargin: 12
            left: parent.left
            right: parent.right
            margins: 24
        }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.09)
    }

    Row {
        id: footer
        anchors {
            bottom: parent.bottom
            bottomMargin: 18
            left: parent.left
            right: parent.right
            margins: 24
        }
        height: 20
        spacing: 10

        Rectangle {
            width: 8
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: root.player && root.player.isPlaying
                   ? root.accent
                   : Qt.rgba(1, 1, 1, 0.25)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.queueItems.length > 0
                  ? (root.currentIndex >= 0
                     ? "Tocando " + (root.currentIndex + 1) + " de " + root.queueItems.length
                     : root.queueItems.length + " faixas na fila")
                  : "Fila vazia"
            color: Qt.rgba(1, 1, 1, 0.55)
            font.family: "Noto Sans"
            font.pixelSize: 12
        }
    }
}