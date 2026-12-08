pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    property var items: []
    property int currentIndex: 0
    property string currentPath: ""
    property bool loading: false

    readonly property string dir: Quickshell.env("HOME") + "/.config/hypr/wallpapers"
    
    
    readonly property string thumbDir: Config.paths.cacheDir + "/wallpaper-thumbs-v440"

    property bool thumbsReady: false
    property bool thumbsGenerating: false
    property int thumbsTotal: 0
    property int thumbsDone: 0
    property var thumbMap: ({})

    readonly property int count: items.length

    function at(index) {
        if (items.length === 0) return ""
        const n = items.length
        const i = ((index % n) + n) % n
        return items[i]
    }

    function thumbFor(path) {
        return thumbMap[path] || ""
    }

    function next() {
        if (items.length === 0) return
        currentIndex = (currentIndex + 1) % items.length
        currentPath = items[currentIndex]
    }

    function prev() {
        if (items.length === 0) return
        currentIndex = (currentIndex - 1 + items.length) % items.length
        currentPath = items[currentIndex]
    }

    function applyCurrent() {
        if (!currentPath) return
        applyProc.command = ["waypaper", "--wallpaper", currentPath]
        applyProc.running = true
    }

    function prepare() {
        refresh()
        if (!thumbsReady && !thumbsGenerating) generateThumbs()
    }

    function refresh() {
        if (listProc.running) return
        loading = true
        listProc.running = true
        if (!readCurrentProc.running) readCurrentProc.running = true
    }

    function generateThumbs() {
        thumbsGenerating = true
        thumbsDone = 0
        thumbsTotal = root.items.length
        thumbsProc.command = ["bash", "-c", script, "_", root.thumbDir, root.dir]
        thumbsProc.running = true
    }

    readonly property string script: `
THUMB_DIR="$1"
WALL_DIR="$2"
mkdir -p "$THUMB_DIR"

find "$WALL_DIR" -maxdepth 1 -type f \
    \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
    -o -iname '*.webp' -o -iname '*.bmp' \\) | sort | while IFS= read -r f; do
    base=$(basename "$f")
    base="\${base%.*}"
    thumb="$THUMB_DIR/\${base}.jpg"
    if [ -f "$thumb" ]; then
        printf 'OK\\t%s\\t%s\\n' "$f" "$thumb"
    fi
done

find "$WALL_DIR" -maxdepth 1 -type f \
    \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
    -o -iname '*.webp' -o -iname '*.bmp' \\) | sort | while IFS= read -r f; do
    base=$(basename "$f")
    base="\${base%.*}"
    thumb="$THUMB_DIR/\${base}.jpg"
    if [ ! -f "$thumb" ]; then
        printf '%s\\0%s\\0' "$f" "$thumb"
    fi
done | xargs -0 -n 2 -P 4 sh -c '
    f="$1"; t="$2"
    if [ -z "$f" ]; then exit 0; fi
    if magick "$f" -thumbnail "440x248^" -gravity center \
            -extent 440x248 -strip -sampling-factor 4:2:0 \
            -quality 82 "$t" 2>/dev/null; then
        printf "OK\\t%s\\t%s\\n" "$f" "$t"
    fi
' _
`

    property Process listProc: Process {
        running: false
        command: ["sh", "-c",
            "find \"" + root.dir + "\" -maxdepth 1 -type f " +
            "\\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' " +
            "-o -iname '*.webp' -o -iname '*.bmp' \\) | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.length > 0)
                root.items = lines
                if (root.currentPath) {
                    const idx = lines.indexOf(root.currentPath)
                    if (idx >= 0) root.currentIndex = idx
                }
                root.loading = false
            }
        }
        onExited: root.loading = false
    }

    property Process readCurrentProc: Process {
        running: false
        command: ["sh", "-c",
            "grep '^wallpaper =' ~/.config/waypaper/config.ini 2>/dev/null | " +
            "head -1 | cut -d'=' -f2- | xargs | sed \"s|~|$HOME|g\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim()
                if (p.length > 0) {
                    root.currentPath = p
                    const idx = root.items.indexOf(p)
                    if (idx >= 0) root.currentIndex = idx
                }
            }
        }
    }

    property Process thumbsProc: Process {
        running: false
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.split("\t")
                if (parts.length < 3 || parts[0] !== "OK") return
                const newMap = Object.assign({}, root.thumbMap)
                newMap[parts[1]] = parts[2]
                root.thumbMap = newMap
                root.thumbsDone += 1
            }
        }
        onExited: {
            root.thumbsGenerating = false
            root.thumbsReady = true
        }
    }

    property Process applyProc: Process {
        running: false
        onExited: applyDelay.start()
    }

    property Timer applyDelay: Timer {
        interval: 800
        onTriggered: if (!readCurrentProc.running) readCurrentProc.running = true
    }
}