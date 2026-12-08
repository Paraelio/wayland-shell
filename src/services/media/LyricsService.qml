import QtQuick
import Quickshell
import Quickshell.Io
import "../../lib/http.js" as Http






QtObject {
    id: root

    property var player: null
    property bool active: false
    property string title: ""
    property string artist: ""

    property var lines: []
    property bool loading: false
    property string lastError: ""
    readonly property int cacheLimit: 64
    property var cache: Http.createCache(cacheLimit)

    property string currentKey: ""
    property string requestKey: ""
    property int tick: 0
    property int retryCount: 0

    readonly property bool hasLyrics: lines.length > 0

    
    
    
    // `tick` is an argument so this binding re-evaluates when the service
    // bumps it, without an effect-less expression statement.
    readonly property string currentLine: root.lineAt(tick)

    function lineAt(_tick): string {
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
        const cached = root.cache.get(key)
        if (cached === undefined)
            return false

        root.lines = cached
        root.loading = false
        root.tick++
        return true
    }

    function pickBestResult(results) {
        if (!Array.isArray(results))
            return null

        const wantedArtist = String(root.artist || "").trim().toLowerCase()
        const wantedTitle = String(root.title || "").trim().toLowerCase()

        let playerDuration = NaN
        if (root.player) {
            const value = Number(root.player.length)
            if (isFinite(value) && value > 0)
                playerDuration = value
        }

        let best = null
        let bestScore = -1

        for (let i = 0; i < results.length; ++i) {
            const item = results[i]
            if (!item)
                continue
            if (item.instrumental)
                continue
            if (typeof item.syncedLyrics !== "string" || item.syncedLyrics.length === 0)
                continue

            let score = 1
            const itemArtist = String(item.artistName || "").toLowerCase()
            const itemTitle = String(item.trackName || "").toLowerCase()

            if (wantedArtist.length > 0) {
                if (itemArtist === wantedArtist)
                    score += 3
                else if (itemArtist.includes(wantedArtist) || wantedArtist.includes(itemArtist))
                    score += 1
            }
            if (wantedTitle.length > 0) {
                if (itemTitle === wantedTitle)
                    score += 3
                else if (itemTitle.includes(wantedTitle) || wantedTitle.includes(itemTitle))
                    score += 1
            }
            if (isFinite(playerDuration) && isFinite(Number(item.duration))) {
                if (Math.abs(Number(item.duration) - playerDuration) <= 2)
                    score += 2
            }

            if (score > bestScore) {
                bestScore = score
                best = item
            }
        }

        return best
    }

    function refreshTrack() {
        const nextKey = keyFor(root.artist, root.title)
        if (nextKey === root.currentKey)
            return

        root.currentKey = nextKey
        root.lines = []
        root.loading = false
        root.lastError = ""
        root.retryCount = 0

        fetchTimer.stop()
        retryTimer.stop()
        backoffTimer.stop()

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

        
        
        
        if (fetchHandle !== null) {
            root.loading = true
            retryTimer.restart()
            return
        }

        root.requestKey = key
        root.loading = true
        root.lastError = ""

        const url = "https://lrclib.net/api/search?artist_name="
            + encodeURIComponent(root.artist.trim())
            + "&track_name="
            + encodeURIComponent(root.title.trim())

        if (fetchHandle)
            fetchHandle.abort()
        fetchHandle = Http.get(url, {
            timeout: 10000,
            onSuccess: (body, status) => {
                root.fetchHandle = null
                const key = root.requestKey
                root.requestKey = ""
                root.handleResponse(key, 0,
                    body + "\n<<HTTP_STATUS:" + status + ">>")
            },
            onError: (message, status) => {
                root.fetchHandle = null
                const key = root.requestKey
                root.requestKey = ""
                root.handleResponse(key, 1, message)
            }
        })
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

    function handleResponse(key, exitCode, output) {
        if (key.length === 0)
            return

        let body = output || ""
        let status = 0

        const marker = "<<HTTP_STATUS:"
        const markerIndex = body.lastIndexOf(marker)
        if (markerIndex >= 0) {
            const end = body.indexOf(">>", markerIndex + marker.length)
            if (end >= 0) {
                status = parseInt(body.substring(markerIndex + marker.length, end), 10) || 0
                body = body.substring(0, markerIndex).trim()
            }
        }

        let newLines = []
        let error = ""
        let retry = false
        let cacheable = false

        if (exitCode !== 0) {
            error = "request failed: " + output
            retry = true
        } else if (status === 429) {
            error = "rate limited"
            retry = true
        } else if (status >= 500) {
            error = "server error " + status
            retry = true
        } else if (status === 404) {
            error = "not found"
            cacheable = true
        } else if (status === 200 || status === 0) {
            if (body.length > 0) {
                try {
                    const data = JSON.parse(body)
                    if (Array.isArray(data)) {
                        cacheable = true
                        const best = pickBestResult(data)
                        if (best)
                            newLines = parseLrc(best.syncedLyrics)
                    } else if (data && typeof data === "object") {
                        if (data.code === 404) {
                            error = "not found"
                            cacheable = true
                        } else if (data.code === 429) {
                            error = "rate limited"
                            retry = true
                        } else if (typeof data.code === "number" && data.code >= 500) {
                            error = "server error " + data.code
                            retry = true
                        } else {
                            error = "unexpected response"
                        }
                    }
                } catch (parseError) {
                    error = "invalid LRCLIB response"
                }
            } else if (status === 200) {
                cacheable = true
            }
        } else {
            error = "http " + status
            retry = status === 408 || status === 425
        }

        if (cacheable)
            root.cache.set(key, newLines)

        
        
        if (key === root.currentKey) {
            root.lastError = error
            root.lines = newLines
            root.tick++

            if (retry && root.retryCount < 2) {
                root.retryCount++
                root.loading = true
                backoffTimer.interval = 1500 * root.retryCount
                backoffTimer.restart()
            } else {
                root.loading = false
                root.retryCount = 0
            }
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

    property Timer backoffTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: root.startFetch()
    }

    property var fetchHandle: null
}