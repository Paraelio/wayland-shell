import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Carousel = require("../../src/lib/carousel.js")

function sorted(array) {
    return array.slice().sort((a, b) => a - b)
}

test("carousel starts with a centered window", () => {
    assert.deepEqual(Carousel.initialWindow(10, 5, 2), [8, 9, 10, 11, 12])
})

test("carousel recycles exactly one slot when moving right", () => {
    const before = Carousel.initialWindow(10, 5, 2)
    const after = Carousel.normalizeWindow(before, 11, 2, 100)
    assert.deepEqual(sorted(after), [9, 10, 11, 12, 13])
    assert.equal(after.filter(item => !before.includes(item)).length, 1)
})

test("carousel recycles exactly one slot when moving left", () => {
    const before = Carousel.initialWindow(10, 5, 2)
    const after = Carousel.normalizeWindow(before, 9, 2, 100)
    assert.deepEqual(sorted(after), [7, 8, 9, 10, 11])
    assert.equal(after.filter(item => !before.includes(item)).length, 1)
})

test("carousel wraps around a small total without duplicates", () => {
    let items = Carousel.initialWindow(0, 5, 2)
    for (let step = 0; step < 7; step++)
        items = Carousel.normalizeWindow(items, step + 1, 2, 5)

    assert.deepEqual(
        sorted(items.map(i => ((i % 5) + 5) % 5)),
        [0, 1, 2, 3, 4]
    )
    assert.deepEqual(
        sorted(items.map(i => i - 7)),
        [-2, -1, 0, 1, 2]
    )
})

test("carousel keeps an invisible preload buffer on both sides", () => {
    const before = Carousel.initialWindow(10, 7, 3)
    assert.deepEqual(before, [7, 8, 9, 10, 11, 12, 13])
    const after = Carousel.normalizeWindow(before, 11, 3, 100)
    assert.deepEqual(sorted(after), [8, 9, 10, 11, 12, 13, 14])
    assert.equal(after.filter(item => !before.includes(item)).length, 1)
    // The item that was in the right buffer is still present and has moved in.
    assert.ok(after.includes(13))
})

test("carousel never mutates the input window", () => {
    const before = [8, 9, 10, 11, 12]
    Carousel.normalizeWindow(before, 11, 2, 100)
    assert.deepEqual(before, [8, 9, 10, 11, 12])
})

test("carousel returns an empty window without a collection", () => {
    assert.deepEqual(Carousel.normalizeWindow([1, 2, 3], 1, 1, 0), [])
})
