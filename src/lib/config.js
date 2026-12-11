// Pure configuration helpers shared by QML and Node unit tests.
// No QML imports here: keep it valid JavaScript so tests can run without a compositor.

var CONFIG_VERSION = 1

function defaults() {
    return {
        "version": CONFIG_VERSION,
        "theme": {
            "palette": "default",
            "externalPalettePath": "",
            "fontFamily": "",
            "fontScale": 1.25,
            "barScale": 1.25,
            "transitionDuration": 500
        },
        "modules": {
            "bar": true,
            "controlCenter": true,
            "launcher": true,
            "notifications": true,
            "media": true,
            "wallpaper": true,
            "apiHub": true,
            "freeGames": false,
            "arxiv": false,
            "euler": false,
            "clipboard": "auto",
            "cava": "auto",
            "capture": "auto",
            "gitHubContributions": ""
        },
        "launcher": {
            "terminal": "auto",
            "shellHistory": true,
            "maxHistory": 200
        },
        "wallpaper": {
            "directory": "",
            "applyCommand": "",
            "applyCommandPhase": "transition",
            "transitionDuration": 720
        },
        "media": {
            "playerDesktopEntry": ""
        },
        "capture": {
            "screenshotDirectory": "",
            "videoDirectory": ""
        },
        "notifications": {
            "expireTimeout": 8000,
            "maxToasts": 3,
            "historyLimit": 100,
            "animationDuration": 180
        },
        "sddm": {
            "enabled": "auto",
            "themeDirectories": []
        }
    }
}

function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

function clone(value) {
    return value === undefined ? undefined : JSON.parse(JSON.stringify(value))
}

function merge(base, override) {
    if (!isPlainObject(base) || !isPlainObject(override))
        return clone(override)

    var out = clone(base)
    for (var key in override) {
        if (!Object.prototype.hasOwnProperty.call(override, key))
            continue
        if (isPlainObject(out[key]) && isPlainObject(override[key]))
            out[key] = merge(out[key], override[key])
        else
            out[key] = clone(override[key])
    }
    return out
}

function readString(section, key, fallback, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (typeof value !== "string") {
        errors.push(prefix + key + ": expected a string; using the default")
        return fallback
    }
    return value
}

function readBool(section, key, fallback, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (typeof value !== "boolean") {
        errors.push(prefix + key + ": expected a boolean; using the default")
        return fallback
    }
    return value
}

function readAutoBool(section, key, fallback, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (value === "auto" || typeof value === "boolean")
        return value
    errors.push(prefix + key + ": expected true, false or \"auto\"; using the default")
    return fallback
}

function readNumber(section, key, fallback, min, max, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (typeof value !== "number" || !isFinite(value)) {
        errors.push(prefix + key + ": expected a number; using the default")
        return fallback
    }
    if (value < min || value > max) {
        errors.push(prefix + key + ": out of range [" + min + ", " + max + "]; clamped")
        return Math.max(min, Math.min(max, value))
    }
    return value
}

function readInt(section, key, fallback, min, max, errors, prefix) {
    var value = readNumber(section, key, fallback, min, max, errors, prefix)
    return Math.round(value)
}

// Durations are integers in milliseconds. Unlike readNumber, an out-of-range
// value is not clamped: it is invalid and falls back to the documented default.
function readDuration(section, key, fallback, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (typeof value !== "number" || !isFinite(value)
            || Math.floor(value) !== value || value < 0 || value > 5000) {
        errors.push(prefix + key + ": expected an integer between 0 and 5000 ms; using the default")
        return fallback
    }
    return value
}

function readEnum(section, key, allowed, fallback, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (typeof value !== "string" || allowed.indexOf(value) < 0) {
        errors.push(prefix + key + ": expected one of " + allowed.join(", ") + "; using the default")
        return fallback
    }
    return value
}

// A bounded list of path strings. Entries are trimmed, de-duplicated and
// rejected when empty or containing control characters; expansion happens
// later through expandPath().
function readStringArray(section, key, fallback, maxItems, maxLength, errors, prefix) {
    var value = section[key]
    if (value === undefined)
        return fallback
    if (!Array.isArray(value)) {
        errors.push(prefix + key + ": expected an array of strings; using the default")
        return fallback
    }
    if (value.length > maxItems) {
        errors.push(prefix + key + ": expected at most " + maxItems + " entries; extra entries ignored")
        value = value.slice(0, maxItems)
    }
    var out = []
    for (var i = 0; i < value.length; i++) {
        if (typeof value[i] !== "string") {
            errors.push(prefix + key + "[" + i + "]: expected a string; ignored")
            continue
        }
        var entry = value[i].trim()
        if (entry.length === 0) {
            errors.push(prefix + key + "[" + i + "]: empty path ignored")
            continue
        }
        if (entry.length > maxLength) {
            errors.push(prefix + key + "[" + i + "]: path is longer than " + maxLength + " characters; ignored")
            continue
        }
        if (/[\u0000-\u001f\u007f]/.test(entry)) {
            errors.push(prefix + key + "[" + i + "]: path contains control characters; ignored")
            continue
        }
        if (out.indexOf(entry) < 0)
            out.push(entry)
    }
    return out
}

function warnUnknown(section, known, errors, prefix) {
    if (!isPlainObject(section))
        return
    for (var key in section) {
        if (!Object.prototype.hasOwnProperty.call(section, key))
            continue
        if (known.indexOf(key) < 0)
            errors.push(prefix + key + ": unknown key ignored")
    }
}

function validate(raw) {
    var errors = []
    var result = defaults()

    if (raw === undefined || raw === null || raw === "")
        return { "value": result, "errors": errors }

    if (!isPlainObject(raw)) {
        errors.push("config: expected a JSON object; using defaults")
        return { "value": result, "errors": errors }
    }

    if (raw.version !== undefined && raw.version !== CONFIG_VERSION)
        errors.push("version: unsupported value " + raw.version + "; expected " + CONFIG_VERSION)
    result.version = CONFIG_VERSION

    if (raw.theme !== undefined) {
        if (!isPlainObject(raw.theme))
            errors.push("theme: expected an object; using defaults")
        else {
            warnUnknown(raw.theme, ["palette", "externalPalettePath", "fontFamily", "fontScale", "barScale", "transitionDuration"], errors, "theme.")
            result.theme.palette = readString(raw.theme, "palette", result.theme.palette, errors, "theme.")
            result.theme.externalPalettePath = readString(raw.theme, "externalPalettePath", result.theme.externalPalettePath, errors, "theme.")
            result.theme.fontFamily = readString(raw.theme, "fontFamily", result.theme.fontFamily, errors, "theme.")
            result.theme.fontScale = readNumber(raw.theme, "fontScale", result.theme.fontScale, 0.75, 2.0, errors, "theme.")
            result.theme.barScale = readNumber(raw.theme, "barScale", result.theme.barScale, 0.75, 2.0, errors, "theme.")
            result.theme.transitionDuration = readDuration(raw.theme, "transitionDuration", result.theme.transitionDuration, errors, "theme.")
        }
    }

    if (raw.modules !== undefined) {
        if (!isPlainObject(raw.modules))
            errors.push("modules: expected an object; using defaults")
        else {
            var moduleKeys = ["bar", "controlCenter", "launcher", "notifications", "media", "wallpaper", "apiHub", "freeGames", "arxiv", "euler", "clipboard", "cava", "capture", "gitHubContributions"]
            warnUnknown(raw.modules, moduleKeys, errors, "modules.")
            result.modules.bar = readBool(raw.modules, "bar", result.modules.bar, errors, "modules.")
            result.modules.controlCenter = readBool(raw.modules, "controlCenter", result.modules.controlCenter, errors, "modules.")
            result.modules.launcher = readBool(raw.modules, "launcher", result.modules.launcher, errors, "modules.")
            result.modules.notifications = readBool(raw.modules, "notifications", result.modules.notifications, errors, "modules.")
            result.modules.media = readBool(raw.modules, "media", result.modules.media, errors, "modules.")
            result.modules.wallpaper = readBool(raw.modules, "wallpaper", result.modules.wallpaper, errors, "modules.")
            result.modules.apiHub = readBool(raw.modules, "apiHub", result.modules.apiHub, errors, "modules.")
            result.modules.freeGames = readBool(raw.modules, "freeGames", result.modules.freeGames, errors, "modules.")
            result.modules.arxiv = readBool(raw.modules, "arxiv", result.modules.arxiv, errors, "modules.")
            result.modules.euler = readBool(raw.modules, "euler", result.modules.euler, errors, "modules.")
            result.modules.clipboard = readAutoBool(raw.modules, "clipboard", result.modules.clipboard, errors, "modules.")
            result.modules.cava = readAutoBool(raw.modules, "cava", result.modules.cava, errors, "modules.")
            result.modules.capture = readAutoBool(raw.modules, "capture", result.modules.capture, errors, "modules.")
            result.modules.gitHubContributions = readString(raw.modules, "gitHubContributions", result.modules.gitHubContributions, errors, "modules.")
        }
    }

    if (raw.launcher !== undefined) {
        if (!isPlainObject(raw.launcher))
            errors.push("launcher: expected an object; using defaults")
        else {
            warnUnknown(raw.launcher, ["terminal", "shellHistory", "maxHistory"], errors, "launcher.")
            result.launcher.terminal = readString(raw.launcher, "terminal", result.launcher.terminal, errors, "launcher.")
            result.launcher.shellHistory = readBool(raw.launcher, "shellHistory", result.launcher.shellHistory, errors, "launcher.")
            result.launcher.maxHistory = readInt(raw.launcher, "maxHistory", result.launcher.maxHistory, 0, 10000, errors, "launcher.")
        }
    }

    if (raw.wallpaper !== undefined) {
        if (!isPlainObject(raw.wallpaper))
            errors.push("wallpaper: expected an object; using defaults")
        else {
            warnUnknown(raw.wallpaper, ["directory", "applyCommand", "applyCommandPhase", "transitionDuration"], errors, "wallpaper.")
            result.wallpaper.directory = readString(raw.wallpaper, "directory", result.wallpaper.directory, errors, "wallpaper.")
            result.wallpaper.applyCommand = readString(raw.wallpaper, "applyCommand", result.wallpaper.applyCommand, errors, "wallpaper.")
            result.wallpaper.applyCommandPhase = readString(raw.wallpaper, "applyCommandPhase", result.wallpaper.applyCommandPhase, errors, "wallpaper.")
            if (result.wallpaper.applyCommandPhase !== "transition" && result.wallpaper.applyCommandPhase !== "display") {
                errors.push("wallpaper.applyCommandPhase: expected \"transition\" or \"display\"; using \"transition\"")
                result.wallpaper.applyCommandPhase = "transition"
            }
            result.wallpaper.transitionDuration = readDuration(raw.wallpaper, "transitionDuration", result.wallpaper.transitionDuration, errors, "wallpaper.")
        }
    }

    if (raw.media !== undefined) {
        if (!isPlainObject(raw.media))
            errors.push("media: expected an object; using defaults")
        else {
            warnUnknown(raw.media, ["playerDesktopEntry"], errors, "media.")
            result.media.playerDesktopEntry = readString(raw.media, "playerDesktopEntry", result.media.playerDesktopEntry, errors, "media.")
        }
    }

    if (raw.capture !== undefined) {
        if (!isPlainObject(raw.capture))
            errors.push("capture: expected an object; using defaults")
        else {
            warnUnknown(raw.capture, ["screenshotDirectory", "videoDirectory"], errors, "capture.")
            result.capture.screenshotDirectory = readString(raw.capture, "screenshotDirectory", result.capture.screenshotDirectory, errors, "capture.")
            result.capture.videoDirectory = readString(raw.capture, "videoDirectory", result.capture.videoDirectory, errors, "capture.")
        }
    }

    if (raw.notifications !== undefined) {
        if (!isPlainObject(raw.notifications))
            errors.push("notifications: expected an object; using defaults")
        else {
            warnUnknown(raw.notifications, ["expireTimeout", "maxToasts", "historyLimit", "animationDuration"], errors, "notifications.")
            // Kept as an integer in 0-60000 ms. 0 disables automatic expiry
            // for notifications that rely on the server default.
            result.notifications.expireTimeout = readInt(raw.notifications, "expireTimeout", result.notifications.expireTimeout, 0, 60000, errors, "notifications.")
            result.notifications.maxToasts = readInt(raw.notifications, "maxToasts", result.notifications.maxToasts, 0, 10, errors, "notifications.")
            result.notifications.historyLimit = readInt(raw.notifications, "historyLimit", result.notifications.historyLimit, 0, 1000, errors, "notifications.")
            result.notifications.animationDuration = readDuration(raw.notifications, "animationDuration", result.notifications.animationDuration, errors, "notifications.")
        }
    }

    if (raw.sddm !== undefined) {
        if (!isPlainObject(raw.sddm))
            errors.push("sddm: expected an object; using defaults")
        else {
            warnUnknown(raw.sddm, ["enabled", "themeDirectories"], errors, "sddm.")
            result.sddm.enabled = readAutoBool(raw.sddm, "enabled", result.sddm.enabled, errors, "sddm.")
            result.sddm.themeDirectories = readStringArray(raw.sddm, "themeDirectories", result.sddm.themeDirectories, 16, 1024, errors, "sddm.")
        }
    }

    warnUnknown(raw, ["version", "theme", "modules", "launcher", "wallpaper", "media", "capture", "notifications", "sddm"], errors, "")
    return { "value": result, "errors": errors }
}

function paths(env) {
    env = env || {}
    var home = env.HOME || ""
    var configHome = env.XDG_CONFIG_HOME || (home ? home + "/.config" : "")
    var stateHome = env.XDG_STATE_HOME || (home ? home + "/.local/state" : "")
    var cacheHome = env.XDG_CACHE_HOME || (home ? home + "/.cache" : "")
    // XDG_RUNTIME_DIR is mandatory in a Wayland session. No fixed /tmp
    // fallback: an empty value simply disables the runtime-file features.
    var runtimeHome = env.XDG_RUNTIME_DIR || ""
    var pictures = env.XDG_PICTURES_DIR || (home ? home + "/Pictures" : "")
    var videos = env.XDG_VIDEOS_DIR || (home ? home + "/Videos" : "")

    return {
        "configDir": configHome ? configHome + "/paraelio-shell" : "",
        "configFile": configHome ? configHome + "/paraelio-shell/config.json" : "",
        "stateDir": stateHome ? stateHome + "/paraelio-shell" : "",
        "cacheDir": cacheHome ? cacheHome + "/paraelio-shell" : "",
        "runtimeDir": runtimeHome ? runtimeHome + "/paraelio-shell" : "",
        "picturesDir": pictures,
        "videosDir": videos
    }
}

function expandPath(value, env) {
    if (!value)
        return ""
    env = env || {}
    var out = value.replace(/\$\{?([A-Z_][A-Z0-9_]*)\}?/g, function(_, name) {
        return env[name] !== undefined ? env[name] : ""
    })
    if (out === "~")
        return env.HOME || ""
    if (out.indexOf("~/") === 0)
        return (env.HOME || "") + out.substring(1)
    return out
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        "CONFIG_VERSION": CONFIG_VERSION,
        "defaults": defaults,
        "merge": merge,
        "validate": validate,
        "paths": paths,
        "expandPath": expandPath
    }
}
