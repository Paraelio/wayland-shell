import QtQuick
import Quickshell
import Quickshell.Io

// Busca letras sincronizadas na LRCLIB e expõe a linha correspondente à
// posição atual do player.
//
// A API /api/get retorna 404 quando a faixa não tem letra cadastrada. Nesse
// caso (e em qualquer falha de rede/parse) a linha exibida fica vazia.
QtObject {
    id: root

    property var player: null
    property bool active: false
    property string title: ""
    property string artist: ""

    property var lines: []
    property bool loading: false
    property string lastError: ""
    property var cache: ({})

    property string currentKey: ""
    property string requestKey: ""
    property int tick: 0

    readonly property bool hasLyrics: lines.length > 0

    // A linha atual é recalculada a cada tick do timer. `player.position` é
    // lido na hora, então não dependemos de positionChanged (que o Quickshell
    // não emite continuamente por padrão).
    readonly property string currentLine: {
        tick

        if (!player || !lines || lines.length === 0)
            return ""

        const position = Number(player.position)
        if (!isFinite(position))
            return ""

        let low = 0
        let high = lines.length - 1
        let found = -1

        while (low <= high) {
            const middle = Math.floor((low + high) / 2)
            if (lines[middle].time <= position) {
                found = middle
                low = middle + 1
            } else {
                high = middle - 1
            }
        }

        return found >= 0 ? lines[found].text : ""
    }

    function keyFor(artistName, trackName) {
        return JSON.stringify([
            String(artistName || "").trim(),
            String(trackName || "").trim()
        ])
    }

    function applyCached(key) {
        const cached = root.cache[key]
        if (cached === undefined)
            return false

        root.lines = cached
        root.loading = false
        root.tick++
        return true
    }

    function refreshTrack() {
        const nextKey = keyFor(root.artist, root.title)
        if (nextKey === root.currentKey)
            return

        root.currentKey = nextKey
        root.lines = []
        root.loading = false
        root.lastError = ""

        fetchTimer.stop()
        retryTimer.stop()

        if (!root.player || root.title.trim().length === 0)
            return

        if (applyCached(nextKey))
            return

        root.loading = true
        fetchTimer.restart()
    }

    function startFetch() {
        if (!root.player || root.title.trim().length === 0) {
            root.loading = false
            return
        }

        const key = keyFor(root.artist, root.title)
        if (key !== root.currentKey) {
            refreshTrack()
            return
        }

        if (applyCached(key))
            return

        // Só existe um processo curl por vez. Se a faixa mudou enquanto uma
        // requisição antiga ainda estava em andamento, tentamos de novo em
        // seguida, sem cancelar a requisição atual.
        if (fetchProc.running) {
            root.loading = true
            retryTimer.restart()
            return
        }

        root.requestKey = key
        root.loading = true
        root.lastError = ""

        const url = "https://lrclib.net/api/get?artist_name="
            + encodeURIComponent(root.artist.trim())
            + "&track_name="
            + encodeURIComponent(root.title.trim())

        fetchProc.command = [
            "curl",
            "-fsS",
            "--max-time", "10",
            "-A", "quickshell-overlay/1.0",
            url
        ]
        fetchProc.running = true
    }

    function parseLrc(text) {
        const result = []
        if (typeof text !== "string" || text.length === 0)
            return result

        let offset = 0
        const offsetMatch = text.match(/\[offset:([+-]?\d+)\]/i)
        if (offsetMatch) {
            const value = Number(offsetMatch[1])
            if (isFinite(value))
                offset = value / 1000
        }

        const rows = text.split(/\r?\n/)

        for (let i = 0; i < rows.length; ++i) {
            const row = rows[i]
            const timestamps = []
            const timestampPattern = /\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]/g
            let match

            while ((match = timestampPattern.exec(row)) !== null) {
                const minutes = Number(match[1])
                const seconds = Number(match[2])
                const fraction = (match[3] || "0") + "00"
                const millis = Number(fraction.substring(0, 3))
                const time = minutes * 60 + seconds + millis / 1000
                if (isFinite(time))
                    timestamps.push(time)
            }

            if (timestamps.length === 0)
                continue

            const content = row
                .replace(/\[[^\]]*\]/g, "")
                .replace(/<[^>]*>/g, "")
                .trim()
            if (content.length === 0)
                continue

            for (let j = 0; j < timestamps.length; ++j) {
                result.push({
                    time: Math.max(0, timestamps[j] + offset),
                    text: content
                })
            }
        }

        result.sort((a, b) => a.time - b.time)
        return result
    }

    function handleResponse(key, exitCode, body) {
        if (key.length === 0)
            return

        let newLines = []
        let error = ""

        if (exitCode !== 0) {
            error = "curl exit " + exitCode
        } else if (body && body.trim().length > 0) {
            try {
                const data = JSON.parse(body)
                if (!data.instrumental && typeof data.syncedLyrics === "string")
                    newLines = parseLrc(data.syncedLyrics)
            } catch (parseError) {
                error = "invalid LRCLIB response"
                newLines = []
            }
        }

        const copy = Object.assign({}, root.cache)
        copy[key] = newLines
        root.cache = copy

        // Uma resposta atrasada de outra faixa não pode alterar o estado da
        // faixa atual (nem o texto, nem o loading, nem o erro).
        if (key === root.currentKey) {
            root.lastError = error
            root.lines = newLines
            root.loading = false
            root.tick++
        }
    }

    onPlayerChanged: refreshTrack()
    onTitleChanged: refreshTrack()
    onArtistChanged: refreshTrack()
    onActiveChanged: {
        if (active)
            tick++
    }

    Component.onCompleted: refreshTrack()

    property Timer positionTimer: Timer {
        interval: 200
        repeat: true
        running: root.active && root.player !== null && root.lines.length > 0
        onTriggered: root.tick++
    }

    property Timer fetchTimer: Timer {
        interval: 350
        repeat: false
        onTriggered: root.startFetch()
    }

    property Timer retryTimer: Timer {
        interval: 200
        repeat: false
        onTriggered: root.startFetch()
    }

    property Process fetchProc: Process {
        id: fetchProcess
        running: false
        command: []

        stdout: StdioCollector {
            id: response
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            const key = root.requestKey
            root.requestKey = ""
            root.handleResponse(key, exitCode, response.text || "")
        }
    }
}
