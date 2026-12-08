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
