import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Surfaces = require("../../src/lib/surfaces.js")

test("surfaces start closed", () => {
    const state = Surfaces.create()
    assert.equal(state.active, "")
    for (const name of Surfaces.SURFACES)
        assert.equal(Surfaces.isOpen(state, name), false)
})

test("opening a surface closes the previous one", () => {
    let state = Surfaces.open(Surfaces.create(), "launcher")
    assert.equal(Surfaces.isOpen(state, "launcher"), true)
    state = Surfaces.open(state, "controlcenter")
    assert.equal(Surfaces.isOpen(state, "launcher"), false)
    assert.equal(Surfaces.isOpen(state, "controlcenter"), true)
})

test("toggle opens and closes the same surface", () => {
    let state = Surfaces.toggle(Surfaces.create(), "wifipicker")
    assert.equal(state.active, "wifipicker")
    state = Surfaces.toggle(state, "wifipicker")
    assert.equal(state.active, "")
    state = Surfaces.toggle(state, "wifipicker")
    assert.equal(state.active, "wifipicker")
})

test("close only affects the active surface", () => {
    const state = Surfaces.open(Surfaces.create(), "launcher")
    assert.equal(Surfaces.close(state, "controlcenter"), state)
    assert.equal(Surfaces.close(state, "launcher").active, "")
})

test("states are immutable so bindings update", () => {
    const state = Surfaces.create()
    const next = Surfaces.open(state, "launcher")
    assert.notEqual(next, state)
    assert.equal(state.active, "")
    assert.equal(next.active, "launcher")
})

test("closeAll clears any surface", () => {
    const state = Surfaces.open(Surfaces.create(), "powermenu")
    assert.equal(Surfaces.closeAll(state).active, "")
    const empty = Surfaces.create()
    assert.equal(Surfaces.closeAll(empty), empty)
})

test("opening an unknown name is allowed but exclusive", () => {
    const state = Surfaces.open(Surfaces.create(), "custom")
    assert.equal(state.active, "custom")
    assert.equal(Surfaces.open(state, "").active, "")
})
