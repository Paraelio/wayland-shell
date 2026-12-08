import QtQuick
import "../../lib/palette.js" as PaletteLib

// Extracts a dominant colour from cover art without an external image tool.
// The image is drawn into a small offscreen Canvas and the pixels are
// quantized in src/lib/palette.js. The cache is bounded so long sessions with
// many covers do not grow without limit.
Item {
    id: extractor

    property string source: ""
    property color dominant: "#6c7a9c"

    readonly property color accent: {
        const h = dominant.hsvHue < 0 ? 0 : dominant.hsvHue
        const s = Math.min(dominant.hsvSaturation, 0.92)
        const v = Math.max(dominant.hsvValue, 0.4)
        return Qt.hsva(h, s, v, 1)
    }

    readonly property color foreground: {
        const l = 0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b
        return l > 0.62 ? "#101014" : "#ffffff"
    }

    readonly property real dominantLuma: 0.299 * dominant.r + 0.587 * dominant.g + 0.114 * dominant.b
    readonly property bool isLight: dominantLuma > 0.55

    function mixWithWhite(color, amount) {
        return Qt.rgba(color.r + (1 - color.r) * amount,
                       color.g + (1 - color.g) * amount,
                       color.b + (1 - color.b) * amount,
                       1)
    }

    readonly property color backgroundStart: mixWithWhite(accent, 0.10)
    readonly property color backgroundEnd: isLight ? "#a6a0a0" : "#000000"
    readonly property real backgroundStartLuma: 0.299 * backgroundStart.r
                                                  + 0.587 * backgroundStart.g
                                                  + 0.114 * backgroundStart.b
    readonly property color contentColor: isLight ? "#101014" : "#ffffff"
    readonly property color topContentColor: backgroundStartLuma > 0.55 ? "#101014" : "#ffffff"

    property var cache: ({})
    property var cacheOrder: []
    readonly property int cacheLimit: 32
    property string lastRequested: ""

    function normalizeSource(url) {
        if (!url)
            return ""

        if (url.startsWith("file://")) {
            try {
                return decodeURIComponent(url.substring(7))
            } catch (e) {
                return url.substring(7)
            }
        }

        return url
    }

    function requestExtraction() {
        const key = normalizeSource(source)
        lastRequested = key

        if (key.length === 0) {
            dominant = "#6c7a9c"
            return
        }

        if (cache[key] !== undefined) {
            dominant = cache[key]
            return
        }

        sampleImage.source = ""
        sampleImage.source = key
    }

    onSourceChanged: requestExtraction()

    function publish(key, color) {
        if (key.length === 0)
            return
        const next = PaletteLib.boundedCachePut(cache, cacheOrder, key, color, cacheLimit)
        cache = next.cache
        cacheOrder = next.order
        if (normalizeSource(source) === key)
            dominant = color
    }

    Image {
        id: sampleImage
        visible: false
        asynchronous: true
        onStatusChanged: {
            if (status === Image.Ready)
                sampler.requestPaint()
        }
    }

    Canvas {
        id: sampler
        width: 32
        height: 32
        visible: false
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (sampleImage.status !== Image.Ready)
                return
            ctx.drawImage(sampleImage, 0, 0, width, height)
            const data = ctx.getImageData(0, 0, width, height).data
            extractor.publish(extractor.lastRequested,
                              PaletteLib.dominantFromRgba(data, width, height))
        }
    }
}
