pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

QtObject {
    id: root

    // --- Collection ---------------------------------------------------------
    property var items: []
    property int currentIndex: 0
    property string currentPath: ""
    property bool loading: false

    // --- Application --------------------------------------------------------
    // requestedPath was validated and is waiting for the background surface.
    // appliedPath is what that surface actually displays.
    // persistedPath is the last value successfully written to disk.
    property string requestedPath: ""
    property string appliedPath: ""
    property string persistedPath: ""
    property bool applying: false
    property bool applyingHook: false
    property string lastError: ""

    // The background surface crossfades for the configured duration. The
    // palette command runs in parallel with it, so a request is never delayed
    // by the transition. The active value is captured when the fade starts so
    // a runtime configuration change cannot retime a transition in progress.
    readonly property int configuredCrossfadeDuration: Config.wallpaper.transitionDuration
    property int activeCrossfadeDuration: 0

    // Every accepted request gets a new generation. Late results from an older
    // request (validation, hook, palette) are discarded instead of overwriting
    // the newest one.
    property int generation: 0

    readonly property bool traceEnabled:
        Quickshell.env("PARAELIO_SHELL_WALLPAPER_TRACE") === "1"
        || Quickshell.env("QUICKMUSE_WALLPAPER_TRACE") === "1"
    property var trace: []

    function traceEvent(event, data) {
        if (!traceEnabled)
            return
        const entry = Object.assign({
            "event": event,
            "t": Date.now(),
            "mono": clock(),
            "generation": generation,
            "path": requestedPath
        }, data || {})
        trace = trace.concat([entry]).slice(-40)
        console.debug("[Wallpapers]", JSON.stringify(entry))
    }

    function clock() {
        // Monotonic milliseconds since this singleton was created.
        return elapsedTimer.elapsedMs()
    }

    readonly property int count: items.length

    readonly property string dir: {
        const configured = Config.expandPath(Config.wallpaper.directory)
        if (configured.length > 0)
            return configured
        return Config.paths.picturesDir
    }

    readonly property string statePath: Config.paths.stateDir.length > 0
                                        ? Config.paths.stateDir + "/wallpaper.json"
                                        : ""

    property bool _stateReady: false
    property bool _listReady: false
    property bool _restorePending: true
    property string _restorePath: ""
    property string _candidatePath: ""
    property string _validatingPath: ""
    property string _desiredDoc: ""
    property string _lastSavedDoc: ""
    property string _writeDoc: ""
    property bool _writing: false
    property int _persistAttempts: 0
    property bool _persistError: false
    property bool _hookOnDisplay: false
    property bool _selectionTouched: false
    property string _hookPath: ""
    property int _hookGeneration: 0
    property int _hookActiveGeneration: 0
    property bool _hookDiscard: false
    property int _requestGeneration: 0
    property int _validatingGeneration: 0
    property double _transitionStartedAt: 0
    property bool _refreshQueued: false
    property string _applyErr: ""

    property bool _stateStarted: false

    function startState() {
        if (_stateStarted)
            return
        _stateStarted = true
        if (statePath.length > 0)
            initProc.running = true
        else
            _stateReady = true
    }

    Component.onCompleted: {
        if (Config.migrationFinished)
            startState()
        refresh()
    }

    property Connections migrationWait: Connections {
        target: Config

        function onMigrationFinishedChanged() {
            if (Config.migrationFinished)
                root.startState()
        }
    }

    onDirChanged: refresh()

    // --- Selection ----------------------------------------------------------
    function at(index) {
        if (items.length === 0) return ""
        const n = items.length
        return items[((index % n) + n) % n]
    }

    function select(index) {
        _selectionTouched = true
        if (items.length === 0) {
            currentIndex = 0
            currentPath = ""
            return
        }
        const n = items.length
        currentIndex = ((index % n) + n) % n
        currentPath = items[currentIndex]
    }

    function next() {
        if (items.length > 0)
            select(currentIndex + 1)
    }

    function prev() {
        if (items.length > 0)
            select(currentIndex - 1)
    }

    function prepare() {
        refresh()
    }

    // --- Apply --------------------------------------------------------------
    function applyCurrent() {
        if (currentPath.length === 0)
            return
        requestApply(currentPath)
    }

    function requestApply(path) {
        if (path.length === 0)
            return
        generation += 1
        _candidatePath = path
        _transitionStartedAt = 0
        _hookOnDisplay = false
        traceEvent("request", { "candidate": path })
        if (validateProc.running)
            return
        startValidation()
    }

    function startValidation() {
        if (_candidatePath.length === 0)
            return
        _validatingPath = _candidatePath
        _validatingGeneration = generation
        // The path is a positional argument, never part of the script text.
        validateProc.command = ["sh", "-c",
            "[ -f \"$1\" ] && [ -r \"$1\" ] && [ -s \"$1\" ]",
            "paraelio-shell-validate", _validatingPath]
        validateProc.running = true
    }

    // Called by the background surface when the crossfade actually starts. The
    // palette command runs from here, in parallel with the fade.
    function markTransitionStarted(path) {
        if (path.length === 0 || path !== requestedPath)
            return
        activeCrossfadeDuration = configuredCrossfadeDuration
        _transitionStartedAt = clock()
        traceEvent("crossfade-start", { "duration": activeCrossfadeDuration })
        // A restored wallpaper (generation 0) and a fade superseded by a newer
        // request must not start a palette command.
        if (_requestGeneration <= 0 || _requestGeneration !== generation)
            return
        if (Config.wallpaper.applyCommandPhase !== "display")
            scheduleHook(path, _requestGeneration)
    }

    // Called by the background surface once an image is actually on screen.
    function markDisplayed(path) {
        if (path.length === 0)
            return
        if (path !== requestedPath && path !== appliedPath)
            return

        displayTimer.stop()
        requestedPath = path
        appliedPath = path
        applying = false
        persist()
        syncSelection()
        traceEvent("crossfade-end", {})

        if (_hookOnDisplay) {
            _hookOnDisplay = false
            scheduleHook(path, _requestGeneration)
        }
    }

    // Called by the background surface when an image cannot be decoded.
    function reportDisplayFailed(path, message) {
        if (path !== requestedPath)
            return
        displayTimer.stop()
        applying = false
        _hookOnDisplay = false
        _hookPath = ""
        _hookGeneration = 0
        if (_hookActiveGeneration > 0)
            _hookDiscard = true
        Colors.rejectPending()
        lastError = message && message.length > 0
                    ? message
                    : "Could not display " + path
        traceEvent("display-failed", { "message": lastError })
        requestedPath = appliedPath
    }

    // --- Persistence --------------------------------------------------------
    function consumeState(raw) {
        let path = ""
        try {
            const data = JSON.parse(raw || "{}")
            if (data && typeof data.path === "string")
                path = data.path
        } catch (e) {
            path = ""
        }
        _restorePath = path
        persistedPath = path
        _lastSavedDoc = path.length > 0 ? JSON.stringify({ "path": path }) : ""
        _stateReady = true
        pumpPersist()
        reconcile()
    }

    function persist() {
        _desiredDoc = JSON.stringify({ "path": appliedPath })
        pumpPersist()
    }

    function pumpPersist() {
        if (!_stateReady || stateFile.path.length === 0 || _writing)
            return
        if (_desiredDoc === _lastSavedDoc) {
            persistedPath = appliedPath
            return
        }
        _writing = true
        _writeDoc = _desiredDoc
        stateFile.setText(_writeDoc)
    }

    // --- Collection loading -------------------------------------------------
    function refresh() {
        if (dir.length === 0) {
            items = []
            loading = false
            _listReady = true
            reconcile()
            return
        }
        if (listProc.running) {
            _refreshQueued = true
            return
        }
        loading = true
        listProc.running = true
    }

    function acceptListing(text) {
        const lines = text.split("\n").filter(line => line.length > 0).sort()
        items = lines
        loading = false
        _listReady = true
        reconcile()
    }

    function reconcile() {
        if (!_stateReady || !_listReady)
            return

        if (_restorePending) {
            _restorePending = false
            if (_restorePath.length > 0) {
                const idx = items.indexOf(_restorePath)
                if (idx >= 0) {
                    currentIndex = idx
                    currentPath = _restorePath
                }
                requestedPath = _restorePath
                applying = requestedPath !== appliedPath
                if (applying)
                    displayTimer.start()
            }
        }
        syncSelection()
    }

    function syncSelection() {
        if (items.length === 0) {
            currentIndex = 0
            currentPath = ""
            return
        }
        let idx = -1
        if (!_selectionTouched && appliedPath.length > 0)
            idx = items.indexOf(appliedPath)
        if (idx < 0 && currentPath.length > 0)
            idx = items.indexOf(currentPath)
        if (idx < 0)
            idx = Math.min(Math.max(currentIndex, 0), items.length - 1)
        currentIndex = idx
        currentPath = items[idx]
    }

    // --- External apply command --------------------------------------------
    // Runs as soon as the wallpaper transition starts (or after it, when the
    // user configured applyCommandPhase: "display"). Only one process runs at a
    // time; a request that arrives meanwhile replaces the pending one, so the
    // newest wallpaper is always the one applied next. No fixed debounce is
    // needed: immediate launch when idle, latest-wins while busy.
    function scheduleHook(path, gen) {
        if (Config.wallpaper.applyCommand.length === 0)
            return
        _hookPath = path
        _hookGeneration = gen
        if (applyProc.running || applyingHook)
            return
        launchHook()
    }

    function launchHook() {
        if (_hookPath.length === 0 || applyProc.running || applyingHook)
            return

        const path = _hookPath
        const gen = _hookGeneration
        _hookPath = ""
        _hookGeneration = 0
        _applyErr = ""
        _hookActiveGeneration = gen
        _hookDiscard = false
        // The path is a positional argument, never interpolated into the
        // user-owned command string. The trap lets the timeout stop the
        // command's child instead of leaving an orphan behind.
        const script = "set -m; child=; "
                     + "trap 'kill -- -\"$child\" 2>/dev/null' TERM INT; "
                     + Config.wallpaper.applyCommand
                     + " \"$1\" & child=$!; wait \"$child\""
        applyProc.command = ["sh", "-c", script, "paraelio-shell-wallpaper", path]
        applyingHook = true
        Colors.beginGeneration(gen)
        applyProc.running = true
        hookTimeout.restart()
        traceEvent("palette-command-start", { "hookGeneration": gen })
    }

    function remainingCrossfade() {
        if (_transitionStartedAt <= 0 || activeCrossfadeDuration <= 0)
            return 0
        const remaining = activeCrossfadeDuration - (clock() - _transitionStartedAt)
        return remaining > 0 ? remaining : 0
    }

    // --- Processes and timers ----------------------------------------------
    property ElapsedTimer elapsedTimer: ElapsedTimer {}

    property Process initProc: Process {
        running: false
        command: ["sh", "-c",
            "mkdir -p -- \"$1\" && if [ ! -s \"$2\" ]; then printf '{}' > \"$2\"; fi",
            "paraelio-shell-state", Config.paths.stateDir, root.statePath]
        onExited: (code) => {
            if (code !== 0) {
                console.warn("[Wallpapers] failed to prepare state at", root.statePath)
                root._stateReady = true
                root.pumpPersist()
                root.reconcile()
                return
            }
            root.stateFile.path = root.statePath
        }
    }

    property FileView stateFile: FileView {
        path: ""
        atomicWrites: true
        printErrors: false

        onLoaded: root.consumeState(text())
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[Wallpapers] failed to load", root.statePath,
                             FileViewError.toString(error))
            root._stateReady = true
            root.pumpPersist()
            root.reconcile()
        }
        onSaved: {
            root._writing = false
            root._lastSavedDoc = root._writeDoc
            try {
                root.persistedPath = JSON.parse(root._writeDoc).path || ""
            } catch (e) {
                root.persistedPath = root.appliedPath
            }
            root._persistAttempts = 0
            if (root._persistError) {
                root._persistError = false
                root.lastError = ""
            }
            root.pumpPersist()
        }
        onSaveFailed: (error) => {
            root._writing = false
            root._persistError = true
            root.lastError = "Could not persist the wallpaper state"
            console.warn("[Wallpapers] failed to save", root.statePath,
                         FileViewError.toString(error))
            if (root._persistAttempts < 3) {
                root._persistAttempts++
                root.persistRetry.restart()
            }
        }
    }

    property Process listProc: Process {
        running: false
        command: root.dir.length > 0
                 ? ["find", root.dir, "-maxdepth", "1", "-type", "f", "(",
                    "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o",
                    "-iname", "*.png", "-o", "-iname", "*.webp", "-o",
                    "-iname", "*.bmp", ")"]
                 : []
        stdout: StdioCollector {
            onStreamFinished: root.acceptListing(text)
        }
        onExited: (code) => {
            root.loading = false
            if (root._refreshQueued) {
                root._refreshQueued = false
                root.refresh()
            }
        }
    }

    property Process validateProc: Process {
        running: false
        onExited: (code) => {
            const validated = root._validatingPath
            if (root._candidatePath !== validated) {
                root.startValidation()
                return
            }
            if (code !== 0) {
                root.lastError = "Wallpaper is not a readable file: " + validated
                root.traceEvent("validation-failed", { "candidate": validated })
                return
            }
            root.lastError = ""
            root.traceEvent("validated", { "candidate": validated })
            if (validated === root.appliedPath) {
                root._requestGeneration = root.generation
                root.scheduleHook(validated, root.generation)
                return
            }
            root.requestedPath = validated
            root._requestGeneration = root.generation
            root.applying = true
            root._hookOnDisplay = Config.wallpaper.applyCommandPhase === "display"
            root.displayTimer.restart()
        }
    }

    property Process applyProc: Process {
        running: false
        stderr: SplitParser {
            onRead: (line) => {
                root._applyErr = (root._applyErr + line + "\n").slice(-2000)
            }
        }
        onExited: (code, status) => {
            root.hookTimeout.stop()
            root.hookKill.stop()
            root.applyingHook = false
            const gen = root._hookActiveGeneration
            root._hookActiveGeneration = 0
            const err = root._applyErr.trim()
            if (code !== 0) {
                root.lastError = "applyCommand failed (" + code + ")"
                                + (err.length > 0 ? ": " + err : "")
                console.warn("[Wallpapers]", root.lastError)
            } else if (err.length > 0) {
                console.warn("[Wallpapers] applyCommand:", err)
            }
            // A palette is only adopted when its command succeeded, still
            // belongs to the newest request, and the wallpaper was not
            // abandoned while it ran.
            const accepted = code === 0 && !root._hookDiscard
                             && gen > 0 && gen === root._requestGeneration
                             && gen === root.generation
            if (accepted)
                Theme.planPaletteTransition(root.remainingCrossfade())
            if (gen > 0)
                Colors.completeGeneration(gen, accepted)
            root._hookDiscard = false
            root._applyErr = ""
            root.traceEvent("palette-command-end", {
                "hookGeneration": gen,
                "code": code,
                "accepted": accepted
            })
            if (root._hookPath.length > 0)
                root.launchHook()
        }
    }

    property Timer displayTimer: Timer {
        interval: 45000
        onTriggered: root.reportDisplayFailed(root.requestedPath,
                                              "Timed out loading " + root.requestedPath)
    }

    property Timer hookTimeout: Timer {
        interval: 15000
        onTriggered: {
            root.lastError = "applyCommand timed out"
            console.warn("[Wallpapers]", root.lastError)
            root.applyProc.signal(15)
            root.hookKill.restart()
        }
    }

    property Timer hookKill: Timer {
        interval: 2000
        onTriggered: root.applyProc.signal(9)
    }

    property Timer persistRetry: Timer {
        interval: 500
        onTriggered: root.pumpPersist()
    }
}
