import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Transition = require("../../src/lib/transition.js")

test("transition duration uses the configured value", () => {
    assert.equal(Transition.resolveDuration(500, 0, 0, 1000), 500)
    assert.equal(Transition.resolveDuration(720, 0, 0, 1000), 720)
})

test("zero or invalid configured durations disable the animation", () => {
    assert.equal(Transition.resolveDuration(0, 600, 1000, 1100), 0)
    assert.equal(Transition.resolveDuration(-1, 0, 0, 0), 0)
    assert.equal(Transition.resolveDuration("500", 0, 0, 0), 0)
    assert.equal(Transition.resolveDuration(NaN, 0, 0, 0), 0)
})

test("a planned remaining time only shortens the transition", () => {
    // 300 ms left of the crossfade, configured maximum is 500.
    assert.equal(Transition.resolveDuration(500, 350, 1000, 1050), 300)
    // The crossfade has more time left than the configured maximum.
    assert.equal(Transition.resolveDuration(500, 900, 1000, 1050), 500)
})

test("an expired plan falls back to the configured duration", () => {
    assert.equal(Transition.resolveDuration(500, 350, 1000, 1500), 500)
    assert.equal(Transition.resolveDuration(500, 350, 0, 1500), 500)
})

test("remaining time is rounded and never negative", () => {
    assert.equal(Transition.resolveDuration(500, 349.6, 1000, 1000.5), 349)
    assert.equal(Transition.resolveDuration(500, 1, 1000, 2000), 500)
})
