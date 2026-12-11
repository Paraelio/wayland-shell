pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"
import "../../lib/sddm.js" as SddmLib

// Unprivileged SDDM theme discovery and state. Mutations always go through the
// root helper via pkexec; this service never writes to /etc or /usr and never
// restarts SDDM.
QtObject {
    id: root

    readonly property string managedConfigPath: SddmLib.MANAGED_CONFIG_PATH
    readonly property string systemThemeDir: SddmLib.SYSTEM_THEME_DIR
    readonly property string helperPath: "/usr/bin/paraelio-sddm-helper"
    readonly property bool sddmInstalled: Capabilities.sddm || Capabilities.sddmGreeterQt6 || Capabilities.sddmGreeterQt5
    // "auto" exposes the panel only on systems that actually run SDDM.
    readonly property bool enabled: Config.sddm.enabled === true || (Config.sddm.enabled === "auto" && sddmInstalled)
    readonly property bool helperAvailable: Capabilities.pkexec && Capabilities.sddmHelper
    readonly property string greeterExecutable: SddmLib.resolvePreviewExecutable(Capabilities.sddmGreeterQt6, Capabilities.sddmGreeterQt5)
    readonly property bool previewAvailable: greeterExecutable.length > 0

    readonly property var home: Config.env.HOME || ""
    readonly property var personalThemeDirectories: {
        const out = [];
        const homeDir = root.home;
        if (homeDir.length > 0) {
            out.push(homeDir + "/.local/share/sddm/themes");
            out.push(homeDir + "/.themes/sddm");
        }
        const configured = Config.sddm.themeDirectories || [];
        for (let i = 0; i < configured.length; i++) {
            const expanded = Config.expandPath(configured[i]);
            const normalized = SddmLib.normalizeAbsolutePath(expanded);
            if (normalized.length > 0 && out.indexOf(normalized) < 0)
                out.push(normalized);
        }
        return out;
    }

    property var themes: []
    property string selectedId: ""
    readonly property var selectedTheme: SddmLib.themeById(themes, selectedId)
    readonly property var activeTheme: SddmLib.themeById(themes, effective.current)

    property var effective: ({
            "current": "",
            "themeDir": "",
            "currentSource": "",
            "themeDirSource": ""
        })
    property var conflicts: []
    // Configuration keys from files that SDDM reads after the managed file.
    // They are informational even before the managed file exists: applying a
    // theme would be blocked by them.
    property var externalOverrides: []
    property bool scanning: false

    property bool busy: false
    property string busyAction: ""
    property string lastError: ""
    property var lastErrorDetails: []
    property string lastMessage: ""

    property bool previewRunning: false
    property string previewError: ""
    property bool _previewStopping: false

    property var _rawThemes: []
    property string _helperStdout: ""
    property string _helperStderr: ""
    property string _previewStderr: ""

    Component.onCompleted: {
        readConfig();
        if (root.enabled)
            scanThemes();
    }

    onEnabledChanged: {
        if (root.enabled) {
            readConfig();
            scanThemes();
        }
    }

    onPersonalThemeDirectoriesChanged: {
        if (root.enabled)
            scanThemes();
    }

    // --- Discovery ----------------------------------------------------------
    property Process scanProc

    scanProc: Process {
        running: false
        command: ["sh", "-c", "for spec in \"$@\"; do src=${spec%%:*}; dir=${spec#*:}; [ -d \"$dir\" ] || continue; for theme in \"$dir\"/*; do [ -d \"$theme\" ] || continue; [ -L \"$theme\" ] && continue; meta=\"$theme/metadata.desktop\"; encoded=\"\"; if [ -f \"$meta\" ] && [ ! -L \"$meta\" ]; then encoded=$(head -c 65536 -- \"$meta\" | base64 -w0 2>/dev/null) || encoded=\"\"; fi; printf 'T\\037%s\\037%s\\037%s\\037%s\\036' \"$src\" \"$dir\" \"$theme\" \"$encoded\"; find \"$theme\" -type f -printf 'F\\037%P\\036' 2>/dev/null || true; done; done", "paraelio-shell-sddm-scan"].concat(SddmLib.scanSpecs(SddmLib.SYSTEM_THEME_DIR, root.personalThemeDirectories))
        onStarted: root.scanning = true
        onExited: root.scanning = false

        stdout: StdioCollector {
            onStreamFinished: root.applyScan(text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim();
                if (message.length > 0)
                    console.warn("[SddmService] scan:", message.split("\n")[0]);
            }
        }
    }

    function scanThemes() {
        if (!root.enabled || scanProc.running)
            return;

        scanProc.running = true;
    }

    function applyScan(text) {
        const scanned = SddmLib.parseThemeScan(text);
        const built = [];
        for (let i = 0; i < scanned.length; i++)
            built.push(SddmLib.buildTheme(scanned[i]));
        root._rawThemes = SddmLib.dedupeThemes(built);
        root.rebuildThemes();
    }

    function rebuildThemes() {
        const sorted = SddmLib.sortThemes(root._rawThemes, root.effective.current);
        root.themes = sorted;
        if (root.selectedId.length > 0 && SddmLib.themeById(sorted, root.selectedId) !== null)
            return;

        const preferred = SddmLib.themeById(sorted, root.effective.current);
        if (preferred !== null) {
            root.selectedId = preferred.id;
            return;
        }
        root.selectedId = sorted.length > 0 ? sorted[0].id : "";
    }

    function select(id) {
        if (SddmLib.themeById(root.themes, id) !== null)
            root.selectedId = id;
    }

    // --- Configuration ------------------------------------------------------
    property Process configProc

    configProc: Process {
        running: false
        command: ["sh", "-c", "for dir in \"$1\" \"$2\"; do [ -d \"$dir\" ] || continue; for f in \"$dir\"/*.conf; do [ -f \"$f\" ] || continue; [ -L \"$f\" ] && continue; printf 'C\\037%s\\037' \"$f\"; base64 -w0 < \"$f\"; printf '\\036'; done; done; if [ -f \"$3\" ] && [ ! -L \"$3\" ]; then printf 'C\\037%s\\037' \"$3\"; base64 -w0 < \"$3\"; printf '\\036'; fi", "paraelio-shell-sddm-config", SddmLib.VENDOR_CONFIG_DIR, SddmLib.SYSTEM_CONFIG_DIR, SddmLib.LEGACY_CONFIG]

        stdout: StdioCollector {
            onStreamFinished: root.applyConfig(text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim();
                if (message.length > 0)
                    console.warn("[SddmService] config:", message.split("\n")[0]);
            }
        }
    }

    function readConfig() {
        if (configProc.running)
            return;

        configProc.running = true;
    }

    function applyConfig(text) {
        const files = SddmLib.parseConfigScan(text);
        root.effective = SddmLib.effectiveTheme(files);
        root.conflicts = SddmLib.analyzeConflicts(files, SddmLib.MANAGED_CONFIG_PATH);
        const overrides = [];
        for (let i = 0; i < files.length; i++) {
            if (!SddmLib.isAfterManaged(files[i].path))
                continue;

            const section = SddmLib.themeSection(files[i].text);
            for (const key of ["Current", "ThemeDir"]) {
                if (Object.prototype.hasOwnProperty.call(section, key))
                    overrides.push({
                        "key": key,
                        "path": files[i].path,
                        "value": section[key]
                    });
            }
        }
        root.externalOverrides = overrides;
        root.rebuildThemes();
    }

    function refresh() {
        root.lastError = "";
        root.lastErrorDetails = [];
        root.lastMessage = "";
        root.previewError = "";
        root.readConfig();
        root.scanThemes();
    }

    // --- Privileged actions -------------------------------------------------
    property Process helperProc

    helperProc: Process {
        running: false
        command: []
        onStarted: {
            root.busy = true;
            root.lastError = "";
            root.lastErrorDetails = [];
            root.lastMessage = "";
        }
        onExited: (exitCode, exitStatus) => {
            // Stream callbacks can be queued after exited; defer the decision
            // so the complete stdout is available.
            Qt.callLater(() => root.finishHelper(exitCode));
        }

        stdout: StdioCollector {
            onStreamFinished: root._helperStdout = text
        }

        stderr: StdioCollector {
            onStreamFinished: root._helperStderr = text
        }
    }

    function finishHelper(exitCode) {
        root.busy = false;
        root.busyAction = "";
        const stdoutText = root._helperStdout || "";
        const stderrText = root._helperStderr || "";
        const parsed = SddmLib.parseHelperOutput(stdoutText);
        if (exitCode === 0 && parsed.ok === true) {
            root.lastMessage = describeSuccess(parsed);
            root.readConfig();
            root.scanThemes();
            return;
        }
        const failure = SddmLib.helperFailure(exitCode, stdoutText, stderrText);
        root.lastError = failure.message || "A operação falhou.";
        root.lastErrorDetails = failure.details || [];
    }

    function describeSuccess(response) {
        switch (response.command) {
        case "apply":
            {
                const label = response.theme && response.theme.name.length > 0 ? response.theme.name : (response.theme && response.theme.id ? response.theme.id : "selecionado");
                return "Tema \"" + label + "\" aplicado. O SDDM usará este tema na próxima tela de login.";
            }
        case "install":
            return "Tema instalado em " + (response.installed || "diretório de temas do sistema") + ".";
        case "remove":
            return "Tema removido.";
        default:
            return "Operação concluída.";
        }
    }

    function runHelper(action, argument) {
        if (root.busy) {
            root.lastError = "Aguarde a operação atual terminar.";
            return false;
        }
        if (!root.enabled) {
            root.lastError = "O SDDM não foi detectado neste sistema.";
            return false;
        }
        if (!root.helperAvailable) {
            root.lastError = "O helper privilegiado do SDDM não está instalado. Consulte docs/sddm.md.";
            return false;
        }
        if (!SddmLib.isSafeThemeId(argument) && action !== "install") {
            root.lastError = "Identificador de tema inválido.";
            return false;
        }
        // argv is always a structured list; nothing is interpolated into a
        // shell and the helper re-validates every argument as root.
        root.busyAction = action;
        helperProc.command = ["pkexec", root.helperPath, action, argument];
        helperProc.running = true;
        return true;
    }

    function applyTheme(id) {
        return runHelper("apply", id);
    }

    function installTheme(path) {
        const normalized = SddmLib.normalizeAbsolutePath(path);
        if (normalized.length === 0) {
            root.lastError = "Caminho de tema inválido.";
            return false;
        }
        return runHelper("install", normalized);
    }

    function removeTheme(id) {
        return runHelper("remove", id);
    }

    // --- Greeter preview ----------------------------------------------------
    property Process previewProc

    previewProc: Process {
        running: false
        command: []
        onStarted: {
            root._previewStopping = false;
            root.previewRunning = true;
            root.previewError = "";
        }
        onExited: (exitCode, exitStatus) => {
            root.previewRunning = false;
            if (!root._previewStopping)
                Qt.callLater(() => root.finishPreview(exitCode));
        }

        stderr: StdioCollector {
            onStreamFinished: root._previewStderr = text
        }
    }

    function finishPreview(exitCode) {
        if (root._previewStopping || previewProc.running || exitCode === 0 || root.previewError.length > 0)
            return;

        const message = (root._previewStderr || "").trim();
        root.previewError = message.length > 0 ? message.split("\n")[0] : "O greeter terminou com código " + exitCode + ".";
    }

    function previewTheme(id) {
        const theme = SddmLib.themeById(root.themes, id);
        if (theme === null || !theme.valid) {
            root.previewError = "O tema não possui um ponto de entrada QML válido.";
            return false;
        }
        if (!root.previewAvailable) {
            root.previewError = "Nenhum sddm-greeter-qt6 ou sddm-greeter-qt5 foi encontrado.";
            return false;
        }
        if (previewProc.running) {
            root._previewStopping = true;
            previewProc.running = false;
        }
        root.previewError = "";
        previewProc.command = SddmLib.previewArguments(theme.path, root.greeterExecutable);
        previewProc.running = true;
        return true;
    }

    function stopPreview() {
        if (previewProc.running) {
            root._previewStopping = true;
            // Keep the panel out of fullscreen until the greeter has exited.
            previewProc.running = false;
        }
    }

    function statusJson() {
        return JSON.stringify({
            "enabled": enabled,
            "sddmInstalled": sddmInstalled,
            "helperAvailable": helperAvailable,
            "previewAvailable": previewAvailable,
            "effective": effective,
            "conflicts": conflicts,
            "externalOverrides": externalOverrides,
            "themes": themes.length,
            "selected": selectedId,
            "active": activeTheme ? activeTheme.id : effective.current,
            "managedConfigPath": managedConfigPath
        });
    }
}
