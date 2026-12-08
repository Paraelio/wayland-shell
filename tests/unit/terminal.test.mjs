import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Terminal = require("../../src/lib/terminal.js")

test("terminal prefers xdg-terminal-exec, then $TERMINAL, then probes", () => {
    const withAll = { "xdg-terminal-exec": true, kitty: true }
    assert.deepEqual(
        Terminal.resolve(withAll, { TERMINAL: "foot", SHELL: "/bin/bash" }, "echo hi"),
        ["xdg-terminal-exec", "sh", "-c", "echo hi; exec /bin/bash"]
    )
    assert.deepEqual(
        Terminal.resolve({ kitty: true }, { TERMINAL: "foot", SHELL: "/bin/bash" }, "echo hi"),
        ["foot", "-e", "sh", "-c", "echo hi; exec /bin/bash"]
    )
    assert.deepEqual(
        Terminal.resolve({ kitty: true }, { SHELL: "/bin/bash" }, "echo hi"),
        ["kitty", "-e", "sh", "-c", "echo hi; exec /bin/bash"]
    )
})

test("terminal uses wezterm start when available", () => {
    assert.deepEqual(
        Terminal.resolve({ wezterm: true }, {}, "ls"),
        ["wezterm", "start", "--", "sh", "-c", "ls; exec sh"]
    )
})

test("terminal returns empty when nothing is available", () => {
    assert.deepEqual(Terminal.resolve({}, {}, "ls"), [])
})
