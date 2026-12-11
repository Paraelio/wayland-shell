// Pure SDDM theme helpers shared by QML and Node unit tests.
//
// The module deliberately contains no QML imports: it must run under Node so
// metadata parsing, configuration precedence and conflict detection can be
// tested without a compositor. Anything that touches the filesystem or needs
// privileges belongs to SddmService.qml and the Go helper instead.

var SYSTEM_THEME_DIR = "/usr/share/sddm/themes"
var MANAGED_CONFIG_PATH = "/etc/sddm.conf.d/99-paraelio-shell.conf"
var MANAGED_CONFIG_NAME = "99-paraelio-shell.conf"
var VENDOR_CONFIG_DIR = "/usr/lib/sddm/sddm.conf.d"
var SYSTEM_CONFIG_DIR = "/etc/sddm.conf.d"
var LEGACY_CONFIG = "/etc/sddm.conf"
var CONVENTIONAL_SCREENSHOTS = ["preview.png", "preview.jpg", "screenshot.png", "screenshot.jpg"]
var MANAGED_HEADER = "# Managed by Paraelio Shell. Unrelated settings are preserved."

function isString(value) {
    return typeof value === "string"
}

function hasOwn(object, key) {
    return object !== null && object !== undefined && Object.prototype.hasOwnProperty.call(object, key)
}

// Desktop-entry values support a small set of backslash escapes. They are
// decoded for display only; no value is ever interpreted as a path or command
// before normalizeRelPath() validates it.
function unescapeDesktopValue(value) {
    return String(value || "").replace(/\\([\\sntr])/g, function (_, code) {
        switch (code) {
        case "s":
            return " "
        case "n":
            return "\n"
        case "t":
            return "\t"
        case "r":
            return "\r"
        default:
            return "\\"
        }
    })
}

function parseDesktopEntry(text) {
    var sections = {"": {}}
    var group = ""
    var present = false
    var lines = String(text || "").replace(/\r\n/g, "\n").replace(/\r/g, "\n").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (line.length === 0 || line.charAt(0) === "#" || line.charAt(0) === ";")
            continue
        if (line.charAt(0) === "[" && line.charAt(line.length - 1) === "]") {
            group = line.substring(1, line.length - 1).trim()
            if (!hasOwn(sections, group))
                sections[group] = {}
            present = true
            continue
        }
        var eq = line.indexOf("=")
        if (eq <= 0)
            continue
        var key = line.substring(0, eq).trim()
        if (key.length === 0)
            continue
        if (!hasOwn(sections, group))
            sections[group] = {}
        sections[group][key] = unescapeDesktopValue(line.substring(eq + 1).trim())
        present = true
    }
    return {"present": present, "sections": sections}
}

function metadataValues(text) {
    var parsed = parseDesktopEntry(text)
    var values = {}
    // Older themes use [Sddm]; current ones use [SddmGreeterTheme]. Merge from
    // the least to the most specific group so a partial group still falls back
    // to the top-level or legacy keys.
    var groups = ["", "Sddm", "SddmGreeterTheme"]
    for (var i = 0; i < groups.length; i++) {
        var section = parsed.sections[groups[i]] || {}
        for (var key in section) {
            if (hasOwn(section, key))
                values[key] = section[key]
        }
    }
    return {
        "present": parsed.present,
        "name": values.Name || "",
        "description": values.Description || "",
        "author": values.Author || "",
        "version": values.Version || "",
        "themeId": values["Theme-Id"] || "",
        "mainScript": values.MainScript || "",
        "configFile": values.ConfigFile || "",
        "screenshot": values.Screenshot || "",
        "qtVersion": values.QtVersion || "",
        "type": values.Type || ""
    }
}

function normalizeAbsolutePath(value) {
    if (!isString(value) || value.length === 0 || value.charAt(0) !== "/")
        return ""
    if (/[\u0000-\u001f\u007f]/.test(value))
        return ""
    var parts = value.split("/")
    var out = []
    for (var i = 0; i < parts.length; i++) {
        var part = parts[i]
        if (part.length === 0 || part === ".")
            continue
        if (part === "..") {
            if (out.length === 0)
                return ""
            out.pop()
            continue
        }
        if (part.indexOf("\\") >= 0)
            return ""
        out.push(part)
    }
    return "/" + out.join("/")
}

function isPathInside(child, parent) {
    var candidate = normalizeAbsolutePath(child)
    var base = normalizeAbsolutePath(parent)
    if (!candidate || !base)
        return false
    if (candidate === base)
        return true
    if (base === "/")
        return candidate.charAt(0) === "/"
    return candidate.indexOf(base + "/") === 0
}

// Returns a cleaned relative path, or "" when the value is absolute, empty,
// contains control characters or tries to escape its base directory.
function normalizeRelPath(value) {
    if (!isString(value))
        return ""
    var raw = value.trim()
    if (raw.length === 0 || raw.charAt(0) === "/")
        return ""
    if (/[\u0000-\u001f\u007f]/.test(raw) || raw.indexOf("\\") >= 0)
        return ""
    var parts = raw.split("/")
    var out = []
    for (var i = 0; i < parts.length; i++) {
        var part = parts[i]
        if (part.length === 0 || part === ".")
            continue
        if (part === "..")
            return ""
        out.push(part)
    }
    return out.join("/")
}

function isSafeThemeId(id) {
    if (!isString(id) || id.length === 0 || id.length > 64)
        return false
    if (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(id))
        return false
    if (id === "." || id === ".." || id.indexOf("..") >= 0)
        return false
    if (id.charAt(id.length - 1) === ".")
        return false
    return true
}

function themeIdFromPath(path) {
    var normalized = normalizeAbsolutePath(path)
    if (!normalized || normalized === "/")
        return ""
    var parts = normalized.split("/")
    return parts[parts.length - 1]
}

function parseIni(text) {
    var sections = {"": {}}
    var group = ""
    var lines = String(text || "").replace(/\r\n/g, "\n").replace(/\r/g, "\n").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (line.length === 0 || line.charAt(0) === "#" || line.charAt(0) === ";")
            continue
        if (line.charAt(0) === "[" && line.charAt(line.length - 1) === "]") {
            group = line.substring(1, line.length - 1).trim()
            if (!hasOwn(sections, group))
                sections[group] = {}
            continue
        }
        var eq = line.indexOf("=")
        if (eq <= 0)
            continue
        var key = line.substring(0, eq).trim()
        if (key.length === 0)
            continue
        if (!hasOwn(sections, group))
            sections[group] = {}
        sections[group][key] = line.substring(eq + 1).trim()
    }
    return sections
}

function themeSection(text) {
    return parseIni(text).Theme || {}
}

// files must be ordered from the lowest to the highest precedence.
function effectiveTheme(files) {
    var result = {
        "current": "",
        "themeDir": "",
        "currentSource": "",
        "themeDirSource": "",
        "entries": []
    }
    for (var i = 0; i < (files || []).length; i++) {
        var file = files[i]
        if (!file || !isString(file.path))
            continue
        var section = themeSection(file.text)
        if (hasOwn(section, "Current")) {
            result.current = section.Current
            result.currentSource = file.path
            result.entries.push({"key": "Current", "path": file.path, "value": section.Current})
        }
        if (hasOwn(section, "ThemeDir")) {
            result.themeDir = section.ThemeDir
            result.themeDirSource = file.path
            result.entries.push({"key": "ThemeDir", "path": file.path, "value": section.ThemeDir})
        }
    }
    return result
}

function configBasename(path) {
    var normalized = normalizeAbsolutePath(path)
    var parts = normalized.split("/")
    return parts[parts.length - 1]
}

// True when a configuration file is read after the Paraelio-managed file.
// Vendor configuration always loses; /etc/sddm.conf always wins.
function isAfterManaged(path) {
    var normalized = normalizeAbsolutePath(path)
    if (!normalized || normalized === MANAGED_CONFIG_PATH)
        return false
    if (normalized === LEGACY_CONFIG)
        return true
    var dir = SYSTEM_CONFIG_DIR + "/"
    if (normalized.indexOf(dir) === 0) {
        var name = configBasename(normalized)
        return name > MANAGED_CONFIG_NAME
    }
    return false
}

function isBeforeManaged(path) {
    var normalized = normalizeAbsolutePath(path)
    if (!normalized || normalized === MANAGED_CONFIG_PATH)
        return false
    if (normalized === LEGACY_CONFIG)
        return false
    if (normalized.indexOf(VENDOR_CONFIG_DIR + "/") === 0)
        return true
    if (normalized.indexOf(SYSTEM_CONFIG_DIR + "/") === 0)
        return configBasename(normalized) < MANAGED_CONFIG_NAME
    return false
}

// Files that would still override `desired` after the managed file is written.
function blockingConflicts(files, desiredCurrent, desiredThemeDir) {
    var conflicts = []
    for (var i = 0; i < (files || []).length; i++) {
        var file = files[i]
        if (!file || !isAfterManaged(file.path))
            continue
        var section = themeSection(file.text)
        if (hasOwn(section, "Current") && section.Current !== desiredCurrent) {
            conflicts.push({
                "key": "Current",
                "path": file.path,
                "value": section.Current,
                "expected": desiredCurrent
            })
        }
        if (hasOwn(section, "ThemeDir") && section.ThemeDir !== desiredThemeDir) {
            conflicts.push({
                "key": "ThemeDir",
                "path": file.path,
                "value": section.ThemeDir,
                "expected": desiredThemeDir
            })
        }
    }
    return conflicts
}

// Conflicts that already affect the effective configuration, reported only
// when the managed file exists and no longer wins.
function analyzeConflicts(files, managedPath) {
    var managed = normalizeAbsolutePath(managedPath || MANAGED_CONFIG_PATH)
    var managedFile = null
    for (var i = 0; i < (files || []).length; i++) {
        if (files[i] && files[i].path === managed) {
            managedFile = files[i]
            break
        }
    }
    if (!managedFile)
        return []
    var managedSection = themeSection(managedFile.text)
    var effective = effectiveTheme(files)
    var out = []
    var keys = ["Current", "ThemeDir"]
    for (var k = 0; k < keys.length; k++) {
        var key = keys[k]
        if (!hasOwn(managedSection, key))
            continue
        var source = key === "Current" ? effective.currentSource : effective.themeDirSource
        var value = key === "Current" ? effective.current : effective.themeDir
        if (source === managed)
            continue
        var overrides = []
        for (var j = 0; j < (files || []).length; j++) {
            var file = files[j]
            if (!file || !isAfterManaged(file.path))
                continue
            var section = themeSection(file.text)
            if (hasOwn(section, key) && section[key] !== managedSection[key])
                overrides.push({"path": file.path, "value": section[key]})
        }
        out.push({
            "key": key,
            "managedValue": managedSection[key],
            "effectiveValue": value,
            "winner": source,
            "overrides": overrides
        })
    }
    return out
}

function updateIni(text, sectionName, updates) {
    var source = String(text || "").replace(/\r\n/g, "\n").replace(/\r/g, "\n")
    var lines = source.split("\n")
    if (lines.length > 0 && lines[lines.length - 1] === "")
        lines.pop()

    var start = -1
    var end = -1
    for (var i = 0; i < lines.length; i++) {
        var header = /^\s*\[([^\]]+)\]\s*$/.exec(lines[i])
        if (!header)
            continue
        if (header[1].trim() === sectionName) {
            start = i
            break
        }
    }

    var keys = []
    for (var key in updates) {
        if (hasOwn(updates, key))
            keys.push(key)
    }

    if (start < 0) {
        if (lines.length > 0 && lines[lines.length - 1].trim().length > 0)
            lines.push("")
        lines.push("[" + sectionName + "]")
        for (var n = 0; n < keys.length; n++)
            lines.push(keys[n] + "=" + updates[keys[n]])
        return lines.join("\n").replace(/\n+$/, "") + "\n"
    }

    end = lines.length
    for (var j = start + 1; j < lines.length; j++) {
        if (/^\s*\[[^\]]+\]\s*$/.test(lines[j])) {
            end = j
            break
        }
    }

    var seen = {}
    var out = []
    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
        var line = lines[lineIndex]
        if (lineIndex > start && lineIndex < end) {
            var trimmed = line.trim()
            var isComment = trimmed.charAt(0) === "#" || trimmed.charAt(0) === ";"
            var eq = line.indexOf("=")
            if (!isComment && eq > 0) {
                var existingKey = line.substring(0, eq).trim()
                if (hasOwn(updates, existingKey)) {
                    if (!seen[existingKey]) {
                        out.push(existingKey + "=" + updates[existingKey])
                        seen[existingKey] = true
                    }
                    continue
                }
            }
        }
        out.push(line)
    }

    var missing = []
    for (var m = 0; m < keys.length; m++) {
        if (!seen[keys[m]])
            missing.push(keys[m])
    }
    if (missing.length > 0) {
        // Insert before the next section header, after the last content line of
        // this section. Empty sections get their keys right after the header.
        var insertAt = start + 1
        for (var scan = start + 1; scan < out.length; scan++) {
            if (/^\s*\[[^\]]+\]\s*$/.test(out[scan]))
                break
            if (out[scan].trim().length > 0)
                insertAt = scan + 1
        }
        var additions = []
        for (var a = 0; a < missing.length; a++)
            additions.push(missing[a] + "=" + updates[missing[a]])
        out.splice.apply(out, [insertAt, 0].concat(additions))
    }
    return out.join("\n").replace(/\n+$/, "") + "\n"
}

function buildManagedConfig(existingText, themeId, themeDir) {
    if (!isString(existingText) || existingText.trim().length === 0) {
        return MANAGED_HEADER + "\n[Theme]\nCurrent=" + themeId + "\nThemeDir=" + themeDir + "\n"
    }
    return updateIni(existingText, "Theme", {
        "Current": themeId,
        "ThemeDir": themeDir
    })
}

var BASE64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

function utf8Decode(bytes) {
    var out = ""
    var i = 0
    while (i < bytes.length) {
        var first = bytes[i++]
        var code = 0
        var needed = 0
        if (first < 0x80) {
            code = first
        } else if ((first & 0xe0) === 0xc0) {
            code = first & 0x1f
            needed = 1
        } else if ((first & 0xf0) === 0xe0) {
            code = first & 0x0f
            needed = 2
        } else if ((first & 0xf8) === 0xf0) {
            code = first & 0x07
            needed = 3
        } else {
            out += "\ufffd"
            continue
        }
        if (i + needed > bytes.length) {
            out += "\ufffd"
            break
        }
        var valid = true
        for (var n = 0; n < needed; n++) {
            var next = bytes[i + n]
            if ((next & 0xc0) !== 0x80) {
                valid = false
                break
            }
            code = (code << 6) | (next & 0x3f)
        }
        if (!valid) {
            out += "\ufffd"
            continue
        }
        i += needed
        if (code > 0xffff) {
            code -= 0x10000
            out += String.fromCharCode(0xd800 + (code >> 10), 0xdc00 + (code & 0x3ff))
        } else {
            out += String.fromCharCode(code)
        }
    }
    return out
}

// Metadata is transported through the scan as base64 so newlines and delimiter
// characters in a theme file cannot forge scan records. Qt.atob is deprecated
// in Qt 6.12 and decodes bytes as a Latin-1 string, so decode UTF-8 here.
function decodeBase64(input) {
    var clean = String(input || "").replace(/\s+/g, "")
    if (clean.length === 0)
        return ""
    if (clean.length % 4 !== 0)
        return ""
    var bytes = []
    for (var i = 0; i < clean.length; i += 4) {
        var c0 = BASE64_ALPHABET.indexOf(clean.charAt(i))
        var c1 = BASE64_ALPHABET.indexOf(clean.charAt(i + 1))
        var c2 = clean.charAt(i + 2) === "=" ? -2 : BASE64_ALPHABET.indexOf(clean.charAt(i + 2))
        var c3 = clean.charAt(i + 3) === "=" ? -2 : BASE64_ALPHABET.indexOf(clean.charAt(i + 3))
        if (c0 < 0 || c1 < 0 || c2 === -1 || c3 === -1)
            return ""
        bytes.push((c0 << 2) | (c1 >> 4))
        if (c2 >= 0)
            bytes.push(((c1 & 0x0f) << 4) | (c2 >> 2))
        if (c3 >= 0)
            bytes.push(((c2 & 0x03) << 6) | c3)
    }
    return utf8Decode(bytes)
}

function screenshotCandidates(declared, manifest) {
    var list = []
    var safeDeclared = normalizeRelPath(declared)
    if (safeDeclared)
        list.push(safeDeclared)
    for (var i = 0; i < CONVENTIONAL_SCREENSHOTS.length; i++) {
        var name = CONVENTIONAL_SCREENSHOTS[i]
        if (manifest.indexOf(name) >= 0 && list.indexOf(name) < 0)
            list.push(name)
    }
    return list
}

// input: {source, baseDir, path, metadataText, manifest}
function buildTheme(input) {
    input = input || {}
    var path = normalizeAbsolutePath(input.path || "")
    var id = isString(input.id) && input.id.length > 0 ? input.id : themeIdFromPath(path)
    var source = input.source === "system" ? "system" : "personal"
    var baseDir = normalizeAbsolutePath(input.baseDir || "")
    var meta = metadataValues(input.metadataText || "")
    var warnings = []

    var manifest = []
    var rawManifest = input.manifest || []
    for (var i = 0; i < rawManifest.length; i++) {
        var entry = normalizeRelPath(rawManifest[i])
        if (entry && manifest.indexOf(entry) < 0)
            manifest.push(entry)
    }

    function contains(relative) {
        return relative.length > 0 && manifest.indexOf(relative) >= 0
    }

    var mainScript = normalizeRelPath(meta.mainScript || "Main.qml")
    var configFile = meta.configFile ? normalizeRelPath(meta.configFile) : ""
    var declaredScreenshot = meta.screenshot ? normalizeRelPath(meta.screenshot) : ""

    if (!meta.present)
        warnings.push("metadata.desktop is missing; using the directory name.")
    else if (!meta.name)
        warnings.push("metadata.desktop does not define Name; using the directory name.")
    if (meta.themeId && meta.themeId !== id)
        warnings.push("Theme-Id \"" + meta.themeId + "\" differs from the directory name \"" + id + "\".")
    if (meta.mainScript && !mainScript)
        warnings.push("MainScript is not a safe relative path; the theme cannot be applied.")
    if (!mainScript)
        warnings.push("No safe QML entry point is declared.")
    else if (!contains(mainScript))
        warnings.push("The QML entry point \"" + mainScript + "\" is missing.")
    if (configFile && !contains(configFile))
        warnings.push("The declared ConfigFile \"" + configFile + "\" is missing.")
    if (meta.screenshot && !declaredScreenshot)
        warnings.push("Screenshot is not a safe relative path; using a conventional preview.")
    if (meta.screenshot && declaredScreenshot && !contains(declaredScreenshot))
        warnings.push("The declared Screenshot \"" + declaredScreenshot + "\" is missing; using a fallback preview.")

    var candidates = screenshotCandidates(declaredScreenshot, manifest)
    if (candidates.length === 0)
        warnings.push("No preview image was found.")

    var safeId = isSafeThemeId(id)
    if (!safeId)
        warnings.push("The directory name is not a valid theme identifier.")

    return {
        "id": id,
        "path": path,
        "baseDir": baseDir,
        "source": source,
        "name": meta.name || id,
        "description": meta.description,
        "author": meta.author,
        "version": meta.version,
        "declaredId": meta.themeId,
        "mainScript": mainScript,
        "configFile": configFile,
        "screenshot": declaredScreenshot,
        "qtVersion": meta.qtVersion,
        "type": meta.type,
        "hasMetadata": meta.present,
        "mainExists": contains(mainScript),
        "configExists": configFile.length === 0 ? true : contains(configFile),
        "screenshotCandidates": candidates,
        "manifest": manifest,
        "valid": safeId && path.length > 0 && mainScript.length > 0 && contains(mainScript),
        "warnings": warnings
    }
}

function dedupeThemes(themes) {
    var groups = {}
    var order = []
    for (var i = 0; i < (themes || []).length; i++) {
        var theme = themes[i]
        if (!theme || !isString(theme.id) || theme.id.length === 0)
            continue
        if (!hasOwn(groups, theme.id)) {
            groups[theme.id] = []
            order.push(theme.id)
        }
        groups[theme.id].push(theme)
    }
    var out = []
    for (var g = 0; g < order.length; g++) {
        var list = groups[order[g]]
        var winner = list[0]
        for (var j = 0; j < list.length; j++) {
            if (list[j].source === "system") {
                winner = list[j]
                break
            }
        }
        var copy = {}
        for (var key in winner) {
            if (hasOwn(winner, key))
                copy[key] = winner[key]
        }
        var shadowed = 0
        for (var k = 0; k < list.length; k++) {
            if (list[k] !== winner)
                shadowed++
        }
        if (shadowed > 0) {
            copy.warnings = (copy.warnings || []).concat([
                shadowed + " personal theme(s) with the same ID are shadowed by the system copy."
            ])
        }
        out.push(copy)
    }
    return out
}

function sortThemes(themes, activeId) {
    var list = (themes || []).slice()
    function nameOf(theme) {
        return String(theme.name || theme.id || "").toLowerCase()
    }
    list.sort(function (a, b) {
        if (a.id === activeId && b.id !== activeId)
            return -1
        if (b.id === activeId && a.id !== activeId)
            return 1
        if (a.source !== b.source)
            return a.source === "system" ? -1 : 1
        var an = nameOf(a)
        var bn = nameOf(b)
        return an < bn ? -1 : (an > bn ? 1 : 0)
    })
    return list
}

function parseHelperOutput(text) {
    var raw = String(text || "").trim()
    if (raw.length === 0) {
        return {
            "ok": false,
            "error": {"code": "empty_response", "message": "The SDDM helper returned no output."}
        }
    }
    try {
        var document = JSON.parse(raw)
        if (!document || typeof document !== "object" || typeof document.ok !== "boolean") {
            return {
                "ok": false,
                "error": {"code": "invalid_response", "message": "The SDDM helper returned an unexpected document."}
            }
        }
        return document
    } catch (error) {
        return {
            "ok": false,
            "error": {"code": "invalid_json", "message": "The SDDM helper returned invalid JSON."}
        }
    }
}

// pkexec reserves 126 for a dismissed dialog and 127 for a denied or failed
// authorization. Prefer the helper's structured error when one is available.
function helperFailure(exitCode, stdout, stderr) {
    var raw = String(stdout || "").trim()
    if (raw.length > 0) {
        var parsed = parseHelperOutput(raw)
        if (parsed && parsed.ok === false && parsed.error)
            return parsed.error
    }
    if (exitCode === 126) {
        return {"code": "auth_cancelled", "message": "Authentication was cancelled."}
    }
    if (exitCode === 127) {
        return {
            "code": "auth_unavailable",
            "message": "Authorization failed. Install the Polkit policy or check that pkexec is available."
        }
    }
    var detail = String(stderr || "").trim()
    if (detail.length > 0)
        return {"code": "helper_failed", "message": detail.split("\n")[0]}
    return {"code": "helper_failed", "message": "The SDDM helper failed with exit code " + exitCode + "."}
}

function previewArguments(themePath, executable) {
    if (!isString(themePath) || themePath.length === 0)
        return []
    var bin = executable && executable.length > 0 ? executable : "sddm-greeter-qt6"
    return [bin, "--test-mode", "--theme", themePath]
}

var RECORD_SEPARATOR = "\x1e"
var FIELD_SEPARATOR = "\x1f"
var MAX_SCAN_THEMES = 512
var MAX_SCAN_FILES = 10000

// The scan Process emits one record per theme (T) followed by one record per
// regular file (F). Paths are positional fields and metadata travels as base64,
// so a theme file cannot forge records by containing separators.
function parseThemeScan(text) {
    var records = String(text || "").split(RECORD_SEPARATOR)
    var themes = []
    var current = null
    for (var i = 0; i < records.length; i++) {
        var fields = records[i].split(FIELD_SEPARATOR)
        var tag = fields[0]
        if (tag === "T" && fields.length >= 5) {
            if (themes.length >= MAX_SCAN_THEMES)
                break
            var baseDir = fields[2]
            var path = fields[3]
            if (hasControlCharacter(baseDir) || hasControlCharacter(path))
                continue
            current = {
                "source": fields[1] === "system" ? "system" : "personal",
                "baseDir": baseDir,
                "path": path,
                "metadataText": decodeBase64(fields.slice(4).join(FIELD_SEPARATOR)),
                "manifest": []
            }
            themes.push(current)
        } else if (tag === "F" && current && fields.length >= 2) {
            var relative = fields.slice(1).join(FIELD_SEPARATOR)
            if (current.manifest.length < MAX_SCAN_FILES && !hasControlCharacter(relative))
                current.manifest.push(relative)
        }
    }
    return themes
}

function hasControlCharacter(value) {
    return /[\u0000-\u001f\u007f]/.test(String(value || ""))
}

// Configuration files are scanned as path plus base64 content in precedence
// order, so an = or newline inside a value cannot break the transport.
function parseConfigScan(text) {
    var records = String(text || "").split(RECORD_SEPARATOR)
    var files = []
    for (var i = 0; i < records.length; i++) {
        var fields = records[i].split(FIELD_SEPARATOR)
        if (fields[0] !== "C" || fields.length < 3)
            continue
        var path = fields[1]
        if (hasControlCharacter(path) || path.charAt(0) !== "/")
            continue
        files.push({"path": path, "text": decodeBase64(fields.slice(2).join(FIELD_SEPARATOR))})
    }
    return files
}

function scanSpecs(systemDir, personalDirs) {
    var specs = []
    if (isString(systemDir) && systemDir.length > 0)
        specs.push("system:" + systemDir)
    for (var i = 0; i < (personalDirs || []).length; i++) {
        var dir = personalDirs[i]
        if (isString(dir) && dir.length > 0)
            specs.push("personal:" + dir)
    }
    return specs
}

function themeById(themes, id) {
    for (var i = 0; i < (themes || []).length; i++) {
        if (themes[i].id === id)
            return themes[i]
    }
    return null
}

function resolvePreviewExecutable(hasQt6, hasQt5) {
    if (hasQt6)
        return "sddm-greeter-qt6"
    if (hasQt5)
        return "sddm-greeter-qt5"
    return ""
}

// Returns the destination index for one arrow-key move in a uniform grid, or -1
// when the move stays at a row or list edge. Horizontal moves stay inside the
// current row; vertical moves by one row and never wrap.
function gridNeighbor(index, dx, dy, columns, count) {
    if (!Number.isInteger(index) || !Number.isInteger(columns) || !Number.isInteger(count))
        return -1
    if (index < 0 || index >= count || columns < 1)
        return -1
    if (dx < 0)
        return index % columns > 0 ? index - 1 : -1
    if (dx > 0)
        return index % columns < columns - 1 && index + 1 < count ? index + 1 : -1
    if (dy < 0)
        return index - columns >= 0 ? index - columns : -1
    if (dy > 0)
        return index + columns < count ? index + columns : -1
    return -1
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        "SYSTEM_THEME_DIR": SYSTEM_THEME_DIR,
        "MANAGED_CONFIG_PATH": MANAGED_CONFIG_PATH,
        "MANAGED_CONFIG_NAME": MANAGED_CONFIG_NAME,
        "VENDOR_CONFIG_DIR": VENDOR_CONFIG_DIR,
        "SYSTEM_CONFIG_DIR": SYSTEM_CONFIG_DIR,
        "LEGACY_CONFIG": LEGACY_CONFIG,
        "CONVENTIONAL_SCREENSHOTS": CONVENTIONAL_SCREENSHOTS,
        "parseDesktopEntry": parseDesktopEntry,
        "metadataValues": metadataValues,
        "normalizeAbsolutePath": normalizeAbsolutePath,
        "normalizeRelPath": normalizeRelPath,
        "isPathInside": isPathInside,
        "isSafeThemeId": isSafeThemeId,
        "themeIdFromPath": themeIdFromPath,
        "parseIni": parseIni,
        "themeSection": themeSection,
        "effectiveTheme": effectiveTheme,
        "isAfterManaged": isAfterManaged,
        "isBeforeManaged": isBeforeManaged,
        "blockingConflicts": blockingConflicts,
        "analyzeConflicts": analyzeConflicts,
        "updateIni": updateIni,
        "buildManagedConfig": buildManagedConfig,
        "decodeBase64": decodeBase64,
        "buildTheme": buildTheme,
        "dedupeThemes": dedupeThemes,
        "sortThemes": sortThemes,
        "parseHelperOutput": parseHelperOutput,
        "helperFailure": helperFailure,
        "previewArguments": previewArguments,
        "RECORD_SEPARATOR": RECORD_SEPARATOR,
        "FIELD_SEPARATOR": FIELD_SEPARATOR,
        "parseThemeScan": parseThemeScan,
        "parseConfigScan": parseConfigScan,
        "scanSpecs": scanSpecs,
        "themeById": themeById,
        "resolvePreviewExecutable": resolvePreviewExecutable,
        "gridNeighbor": gridNeighbor,
        "hasControlCharacter": hasControlCharacter
    }
}
