import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Palette = require("../../src/lib/palette.js")

function pixels(list) {
    const data = []
    for (const [r, g, b, a] of list)
        data.push(r, g, b, a === undefined ? 255 : a)
    return data
}

test("palette averages a single color exactly", () => {
    const data = pixels([[255, 0, 0], [255, 0, 0]])
    assert.equal(Palette.dominantFromRgba(data, 2, 1), "#ff0000")
})

test("palette prefers saturated colors over neutral ones", () => {
    const data = pixels([
        [128, 128, 128], [128, 128, 128], [128, 128, 128],
        [0, 0, 255]
    ])
    assert.equal(Palette.dominantFromRgba(data, 4, 1), "#0000ff")
})

test("palette ignores transparent and near-black pixels", () => {
    const data = pixels([
        [0, 0, 0], [10, 10, 10], [0, 255, 0, 0],
        [0, 200, 0]
    ])
    assert.equal(Palette.dominantFromRgba(data, 4, 1), "#00c800")
})

test("palette has a stable fallback", () => {
    assert.equal(Palette.dominantFromRgba([], 0, 0), "#6c7a9c")
    assert.equal(Palette.dominantFromRgba(pixels([[0, 0, 0]]), 1, 1), "#6c7a9c")
})

function externalPalette(overrides) {
    const special = { background: "#101010", foreground: "#eeeeee", cursor: "#ffffff" }
    const colors = {}
    for (let i = 0; i < 16; i++)
        colors["color" + i] = "#" + i.toString(16).padStart(2, "0").repeat(3)
    return Object.assign({ special, colors }, overrides || {})
}

test("external palette accepts a complete document", () => {
    const parsed = Palette.parseExternalPalette(JSON.stringify(externalPalette()))
    assert.equal(parsed.special.background, "#101010")
    assert.equal(parsed.colors.color15, "#0f0f0f")
})

test("external palette rejects empty, truncated and malformed documents", () => {
    const full = JSON.stringify(externalPalette())
    assert.equal(Palette.parseExternalPalette(""), null)
    assert.equal(Palette.parseExternalPalette("   "), null)
    assert.equal(Palette.parseExternalPalette(full.slice(0, full.length - 10)), null)
    assert.equal(Palette.parseExternalPalette("[]"), null)
    assert.equal(Palette.parseExternalPalette("null"), null)
})

test("external palette rejects incomplete documents", () => {
    const noSpecial = externalPalette()
    delete noSpecial.special
    assert.equal(Palette.parseExternalPalette(JSON.stringify(noSpecial)), null)

    const noColors = externalPalette()
    delete noColors.colors
    assert.equal(Palette.parseExternalPalette(JSON.stringify(noColors)), null)

    const missingColor = externalPalette()
    delete missingColor.colors.color7
    assert.equal(Palette.parseExternalPalette(JSON.stringify(missingColor)), null)

    const missingBackground = externalPalette({ special: { foreground: "#eeeeee" } })
    assert.equal(Palette.parseExternalPalette(JSON.stringify(missingBackground)), null)

    const emptyColor = externalPalette()
    emptyColor.colors.color2 = ""
    assert.equal(Palette.parseExternalPalette(JSON.stringify(emptyColor)), null)
})
