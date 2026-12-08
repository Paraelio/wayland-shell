// Pure color quantization for cover-art palette extraction.
// `data` is an RGBA byte sequence (Uint8ClampedArray or a plain array).

function dominantFromRgba(data, width, height) {
    if (!data || !width || !height)
        return "#6c7a9c"

    const buckets = {}
    const pixels = Math.min(width * height, Math.floor(data.length / 4))

    for (let i = 0; i < pixels; i++) {
        const o = i * 4
        const r = data[o]
        const g = data[o + 1]
        const b = data[o + 2]
        const a = data[o + 3]
        if (a < 128)
            continue

        const max = Math.max(r, g, b)
        const min = Math.min(r, g, b)
        const value = max / 255
        const saturation = max === 0 ? 0 : (max - min) / max

        // Ignore near-black and near-white pixels: they carry little identity.
        if (value < 0.08)
            continue
        if (value > 0.95 && saturation < 0.05)
            continue

        const key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4)
        const weight = 1 + saturation * 3
        if (!buckets[key])
            buckets[key] = { score: 0, count: 0, r: 0, g: 0, b: 0 }
        const bucket = buckets[key]
        bucket.score += weight
        bucket.count += 1
        bucket.r += r
        bucket.g += g
        bucket.b += b
    }

    let best = null
    for (const key in buckets) {
        if (!Object.prototype.hasOwnProperty.call(buckets, key))
            continue
        if (!best || buckets[key].score > best.score)
            best = buckets[key]
    }

    if (!best || best.count === 0)
        return "#6c7a9c"

    const r = Math.round(best.r / best.count)
    const g = Math.round(best.g / best.count)
    const b = Math.round(best.b / best.count)
    return toHex(r, g, b)
}

// Validate an external palette document (pywal colors.json or any generator
// producing the same shape). A half-written or incomplete file returns null so
// callers keep the last good palette instead of dropping to fallback colours.
function parseExternalPalette(raw) {
    if (typeof raw !== "string" || raw.trim().length === 0)
        return null

    var parsed
    try {
        parsed = JSON.parse(raw)
    } catch (e) {
        return null
    }

    if (!isObject(parsed))
        return null
    if (!isObject(parsed.special) || !isObject(parsed.colors))
        return null
    if (!isColor(parsed.special.background) || !isColor(parsed.special.foreground))
        return null

    for (var i = 0; i < 16; i++) {
        if (!isColor(parsed.colors["color" + i]))
            return null
    }
    return parsed
}

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

function isColor(value) {
    return typeof value === "string" && value.trim().length > 0
}

function toHex(r, g, b) {
    function part(value) {
        const text = Math.max(0, Math.min(255, value)).toString(16)
        return text.length === 1 ? "0" + text : text
    }
    return "#" + part(r) + part(g) + part(b)
}

// Insert into a bounded insertion-ordered cache. The least recently added key
// is evicted first; re-inserting a key moves it to the end. Returns new objects
// so QML bindings observe the change.
function boundedCachePut(cache, order, key, value, limit) {
    const next = Object.assign({}, cache || {})
    const nextOrder = (order || []).filter(function(entry) { return entry !== key })
    nextOrder.push(key)
    next[key] = value
    while (nextOrder.length > limit) {
        const oldest = nextOrder.shift()
        delete next[oldest]
    }
    return { cache: next, order: nextOrder }
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        dominantFromRgba: dominantFromRgba,
        parseExternalPalette: parseExternalPalette,
        toHex: toHex,
        boundedCachePut: boundedCachePut
    }
}
