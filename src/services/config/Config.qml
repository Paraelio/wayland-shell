pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../lib/config.js" as ConfigLib

QtObject {
    id: root

    readonly property var env: ({
        "HOME": Quickshell.env("HOME") || "",
        "XDG_CONFIG_HOME": Quickshell.env("XDG_CONFIG_HOME") || "",
        "XDG_STATE_HOME": Quickshell.env("XDG_STATE_HOME") || "",
        "XDG_CACHE_HOME": Quickshell.env("XDG_CACHE_HOME") || "",
        "XDG_RUNTIME_DIR": Quickshell.env("XDG_RUNTIME_DIR") || "",
        "XDG_PICTURES_DIR": Quickshell.env("XDG_PICTURES_DIR") || "",
        "XDG_VIDEOS_DIR": Quickshell.env("XDG_VIDEOS_DIR") || ""
    })

    readonly property var paths: ConfigLib.paths(env)
    readonly property string configPath: paths.configFile

    // Legacy QuickMuse data is copied into the new XDG directories before the
    // configuration is read. The collector stays empty until that finishes so
    // migrated state files are never read from a half-prepared directory.
    property bool migrationFinished: false
    property bool migrationFailed: false

    property Process migrate: Process {
        running: false
        command: ["bash", Quickshell.shellPath("scripts/migrate-user-data.sh"), "--quiet"]
        stderr: StdioCollector {
            onStreamFinished: {
                const message = text.trim()
                if (message.length > 0)
                    console.warn("[Migration]", message)
            }
        }
        onExited: (code) => {
            root.migrationFinished = true
            root.migrationFailed = code !== 0
            if (code !== 0)
                console.warn("[Migration] legacy user data migration failed with code", code)
        }
    }

    property FileView file: FileView {
        path: root.migrationFinished ? root.configPath : ""
        watchChanges: true
        // A missing config file is the normal first-run state.
        printErrors: false
        onFileChanged: reload()
        onTextChanged: Qt.callLater(root.reportErrors)
        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[Config] failed to read", root.configPath,
                             FileViewError.toString(error))
        }
    }

    readonly property var parsed: {
        try {
            const text = file.text() || ""
            return text.trim().length > 0 ? JSON.parse(text) : ({})
        } catch (e) {
            return ({})
        }
    }

    readonly property var validated: ConfigLib.validate(parsed)
    readonly property var value: validated.value
    readonly property var errors: validated.errors

    readonly property var theme: value.theme
    readonly property var modules: value.modules
    readonly property var launcher: value.launcher
    readonly property var wallpaper: value.wallpaper
    readonly property var media: value.media
    readonly property var capture: value.capture
    readonly property var notifications: value.notifications

    property var _reported: ({})

    function reportErrors(): void {
        for (let i = 0; i < errors.length; i++) {
            const message = errors[i]
            if (root._reported[message])
                continue
            const next = Object.assign({}, root._reported)
            next[message] = true
            root._reported = next
            console.warn("[Config]", message)
        }
    }

    // "auto" is resolved by Capabilities; true/false is an explicit user choice.
    function moduleEnabled(name): bool {
        return modules[name] === true
    }

    function moduleAuto(name): bool {
        return modules[name] === "auto"
    }

    function expandPath(value): string {
        return ConfigLib.expandPath(value, env)
    }

    // The runtime directory holds short-lived handshake files. It must exist and
    // be private before capture/clipboard use it.
    property Process runtimeInit: Process {
        running: false
        command: ["sh", "-c",
            "umask 077; mkdir -p -- \"$1\"; chmod 700 -- \"$1\"",
            "paraelio-shell-runtime", root.paths.runtimeDir]
    }

    Component.onCompleted: {
        root.migrate.running = true
        if (root.paths.runtimeDir.length > 0)
            root.runtimeInit.running = true
    }
}
