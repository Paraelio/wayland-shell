import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Session = require("../../src/lib/session.js")

test("session prefers hyprlock, then swaylock, then loginctl", () => {
    assert.deepEqual(Session.lockCommand({ hyprlock: true, swaylock: true }), ["hyprlock"])
    assert.deepEqual(Session.lockCommand({ swaylock: true }), ["swaylock"])
    assert.deepEqual(Session.lockCommand({}), ["loginctl", "lock-session"])
})
