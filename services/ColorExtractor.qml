import QtQuick
import Quickshell
import Quickshell.Io

// Extrai a cor dominante da capa usando ImageMagick.
//
// O processo só roda quando a URL muda (e não está no cache), evitando
// disparar `magick` a cada frame. URLs http(s) funcionam porque o pacote do
// ImageMagick desta máquina tem o delegate de curl habilitado.
QtObject {
    id: extractor

    property string source: ""
    property color dominant: "#6c7a9c"

    readonly property color accent: {
        // A cor dominante pode ser quase preta; clareia o suficiente para
        // manter o botão de play legível sobre o fundo do overlay.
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

    // Gradiente tonal: a cor principal clareada no topo e preto/branco na
    // base, acompanhando a luminosidade da capa.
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

        // Não use shell: a URL é passada como argumento e não há injeção.
        proc.running = false
        proc.command = [
            "magick",
            key,
            "-resize", "1x1!",
            "-depth", "8",
            "-format", "%[hex:p{0,0}]",
            "info:-"
        ]
        restartTimer.restart()
    }

    onSourceChanged: requestExtraction()

    property Timer restartTimer: Timer {
        interval: 30
        repeat: false
        onTriggered: extractor.proc.running = true
    }

    property Process proc: Process {
        id: magickProc
        running: false
        command: []

        stdout: StdioCollector {
            waitForEnd: true

            onStreamFinished: {
                const key = extractor.lastRequested
                const value = (text || "").trim()
                const match = value.match(/#?([0-9a-fA-F]{6})/)

                if (!match)
                    return

                const color = "#" + match[1].toLowerCase()
                const copy = Object.assign({}, extractor.cache)
                copy[key] = color
                extractor.cache = copy

                if (extractor.normalizeSource(extractor.source) === key)
                    extractor.dominant = color
            }
        }
    }
}
