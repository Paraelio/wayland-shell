// Pure notification helpers shared by Notifs.qml and Node unit tests.
// No QML imports here: keep it valid JavaScript so tests can run without a
// compositor. Notification objects from Quickshell are passed through intact
// when an action must be invoked; everything else is plain data.

var URGENCY = {
    "LOW": 0,
    "NORMAL": 1,
    "CRITICAL": 2
}

var DEFAULT_EXPIRE_TIMEOUT = 8000
var DEFAULT_MAX_TOASTS = 3
var DEFAULT_HISTORY_LIMIT = 100
var DEFAULT_ANIMATION_DURATION = 180

function isFiniteNumber(value) {
    return typeof value === "number" && isFinite(value)
}

function clampInt(value, fallback, min, max) {
    if (!isFiniteNumber(value))
        return fallback
    return Math.max(min, Math.min(max, Math.round(value)))
}

// expireTimeout follows the Freedesktop convention: seconds, -1 means "server
// default" and 0 means "never expire". Critical notifications stay visible
// until dismissed when the sender did not ask for a specific timeout; low
// urgency uses a shorter default so it does not compete with normal messages.
function resolveExpireTimeout(expireTimeoutSeconds, urgency, fallbackMs) {
    var fallback = isFiniteNumber(fallbackMs)
        ? Math.max(0, Math.round(fallbackMs))
        : DEFAULT_EXPIRE_TIMEOUT

    if (!isFiniteNumber(expireTimeoutSeconds))
        expireTimeoutSeconds = -1

    if (expireTimeoutSeconds === 0)
        return 0
    if (expireTimeoutSeconds > 0)
        return Math.max(0, Math.round(expireTimeoutSeconds * 1000))

    if (urgency === URGENCY.CRITICAL)
        return 0
    if (urgency === URGENCY.LOW)
        return Math.round(fallback * 0.6)
    return fallback
}

function expiresAt(now, timeoutMs) {
    return timeoutMs > 0 ? now + timeoutMs : 0
}

function isExpired(record, now) {
    return !!record && record.live === true
        && record.expiresAt > 0 && now >= record.expiresAt
}

// Pausing freezes the remaining time instead of trusting the original
// deadline, so hovering does not shorten or extend the configured timeout.
function pause(record, now) {
    if (!record || record.live !== true || !(record.expiresAt > now))
        return record
    return Object.assign({}, record, {
        "paused": true,
        "remainingMs": record.expiresAt - now,
        "expiresAt": 0
    })
}

function resume(record, now) {
    if (!record || record.paused !== true)
        return record
    return Object.assign({}, record, {
        "paused": false,
        "expiresAt": now + Math.max(0, record.remainingMs || 0),
        "remainingMs": 0
    })
}

// QML exposes C++ sequence types (QVariantList, QList<QObject*>) as array-like
// objects with a length and indexed access, which Array.isArray rejects. Treat
// both real JS arrays and those sequences as lists.
function isList(value) {
    return Array.isArray(value)
        || (value !== null && typeof value === "object" && typeof value.length === "number")
}

function findById(records, id) {
    if (!isList(records))
        return null
    for (var i = 0; i < records.length; i++) {
        if (records[i] && records[i].id === id)
            return records[i]
    }
    return null
}

// A repeated id replaces the previous notification, moving it back to the
// newest position. Freedesktop servers reuse the id to update a notification.
function upsert(records, record) {
    var out = []
    if (isList(records)) {
        for (var i = 0; i < records.length; i++) {
            if (records[i] && records[i].id !== record.id)
                out.push(records[i])
        }
    }
    out.unshift(record)
    return out
}

function removeById(records, id) {
    if (!isList(records))
        return []
    var out = []
    for (var i = 0; i < records.length; i++) {
        if (records[i] && records[i].id !== id)
            out.push(records[i])
    }
    return out
}

function archive(record) {
    if (!record)
        return record
    return Object.assign({}, record, {
        "live": false,
        "showToast": false,
        "expiresAt": 0,
        "paused": false,
        "remainingMs": 0,
        "actions": [],
        "notification": null
    })
}

function replaceById(records, record) {
    if (!isList(records))
        return [record]
    var out = []
    for (var i = 0; i < records.length; i++) {
        var item = records[i]
        out.push(item && item.id === record.id ? record : item)
    }
    return out
}

// The history limit applies to archived entries. Live toasts are always
// retained until they expire or are dismissed, otherwise a limit of 0 would
// make toast popups impossible.
function trimHistory(records, limit) {
    if (!isList(records))
        return []
    var maxArchived = clampInt(limit, DEFAULT_HISTORY_LIMIT, 0, Number.MAX_SAFE_INTEGER)
    var archived = 0
    var out = []
    for (var i = 0; i < records.length; i++) {
        var record = records[i]
        if (!record)
            continue
        if (record.live === true) {
            out.push(record)
            continue
        }
        if (archived >= maxArchived)
            continue
        archived++
        out.push(record)
    }
    return out
}

function visibleToasts(records, maxToasts) {
    if (!isList(records))
        return []
    var max = clampInt(maxToasts, DEFAULT_MAX_TOASTS, 0, Number.MAX_SAFE_INTEGER)
    var out = []
    for (var i = 0; i < records.length && out.length < max; i++) {
        var record = records[i]
        if (record && record.live === true && record.showToast !== false)
            out.push(record)
    }
    return out
}

function groupKey(record) {
    var name = record && typeof record.appName === "string"
        ? record.appName.trim()
        : ""
    return name.length > 0 ? name : "Notification"
}

function groupByApp(records) {
    if (!isList(records))
        return []

    var groups = []
    // Null-prototype map: application names are untrusted and may equal keys
    // such as "__proto__".
    var byKey = Object.create(null)
    for (var i = 0; i < records.length; i++) {
        var record = records[i]
        if (!record)
            continue
        var key = groupKey(record)
        var group = byKey[key]
        if (!group) {
            group = {
                "key": key,
                "appName": key,
                "appIcon": "",
                "entries": [],
                "count": 0,
                "latest": 0,
                "hasCritical": false
            }
            byKey[key] = group
            groups.push(group)
        }
        group.entries.push(record)
        group.count++
        if (!group.appIcon && record.appIcon)
            group.appIcon = record.appIcon
        if (record.timestamp > group.latest)
            group.latest = record.timestamp
        if (record.urgency === URGENCY.CRITICAL)
            group.hasCritical = true
    }

    groups.sort(function(a, b) {
        if (b.latest !== a.latest)
            return b.latest - a.latest
        return a.appName.localeCompare(b.appName)
    })
    return groups
}

// Quickshell turns any image-path that is not a file:// URI into a themed icon
// lookup. That is wrong for URLs (an app avatar served over https becomes the
// missing-image placeholder). Prefer the original hint when it is a URI that
// Image can load directly, and fall back to the server-provided value for icon
// names and embedded image-data handles.
function imageSource(hints, fallback) {
    var map = hints || {}
    var raw = map["image-path"] || map["image_path"] || ""
    if (typeof raw === "string") {
        var schemes = ["file:", "http:", "https:", "qrc:", "data:"]
        for (var i = 0; i < schemes.length; i++) {
            if (raw.indexOf(schemes[i]) === 0)
                return raw
        }
    }
    return typeof fallback === "string" ? fallback : ""
}

function findAction(actions, identifier) {
    if (!isList(actions))
        return null
    for (var i = 0; i < actions.length; i++) {
        if (actions[i] && actions[i].identifier === identifier)
            return actions[i]
    }
    return null
}

function defaultAction(actions) {
    return findAction(actions, "default")
}

function nonDefaultActions(actions) {
    if (!isList(actions))
        return []
    var out = []
    for (var i = 0; i < actions.length; i++) {
        var action = actions[i]
        if (action && action.identifier !== "default")
            out.push(action)
    }
    return out
}

function pad2(value) {
    return value < 10 ? "0" + value : String(value)
}

var dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

// Locale-independent relative timestamp: short enough for the notification
// center, deterministic for tests. Older entries fall back to a calendar date.
function formatTimestamp(timestamp, now) {
    if (!isFiniteNumber(timestamp) || timestamp <= 0)
        return ""
    now = isFiniteNumber(now) ? now : Date.now()
    var diff = Math.max(0, now - timestamp)

    if (diff < 60000)
        return "now"
    if (diff < 3600000)
        return Math.floor(diff / 60000) + "m"
    if (diff < 86400000)
        return Math.floor(diff / 3600000) + "h"

    var date = new Date(timestamp)
    if (diff < 604800000)
        return dayNames[date.getDay()] + " " + pad2(date.getHours()) + ":" + pad2(date.getMinutes())

    return date.getFullYear() + "-" + pad2(date.getMonth() + 1) + "-" + pad2(date.getDate())
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        "URGENCY": URGENCY,
        "DEFAULT_EXPIRE_TIMEOUT": DEFAULT_EXPIRE_TIMEOUT,
        "DEFAULT_MAX_TOASTS": DEFAULT_MAX_TOASTS,
        "DEFAULT_HISTORY_LIMIT": DEFAULT_HISTORY_LIMIT,
        "DEFAULT_ANIMATION_DURATION": DEFAULT_ANIMATION_DURATION,
        "resolveExpireTimeout": resolveExpireTimeout,
        "expiresAt": expiresAt,
        "isExpired": isExpired,
        "pause": pause,
        "resume": resume,
        "findById": findById,
        "upsert": upsert,
        "removeById": removeById,
        "archive": archive,
        "replaceById": replaceById,
        "trimHistory": trimHistory,
        "visibleToasts": visibleToasts,
        "groupKey": groupKey,
        "groupByApp": groupByApp,
        "imageSource": imageSource,
        "findAction": findAction,
        "defaultAction": defaultAction,
        "nonDefaultActions": nonDefaultActions,
        "formatTimestamp": formatTimestamp
    }
}
