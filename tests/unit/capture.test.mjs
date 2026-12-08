import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Capture = require("../../src/lib/capture.js")

test("capture passes geometry and output paths as arguments", () => {
    const argv = Capture.recordingCommand(
        "/run/user/1000/quickmuse/geometry file",
        "/home/user/Videos/quickmuse 'quote'.mp4",
        {}
    )
    assert.equal(argv[0], "sh")
    assert.equal(argv[1], "-c")
    assert.ok(!argv[2].includes("/run/user"))
    assert.ok(!argv[2].includes("quote"))
    assert.equal(argv[4], "/run/user/1000/quickmuse/geometry file")
    assert.equal(argv[5], "/home/user/Videos/quickmuse 'quote'.mp4")
})

test("capture never interpolates audio device names into the script", () => {
    const mic = 'mic$(touch /tmp/pwned)'
    const monitor = 'monitor"; touch /tmp/pwned; "'
    const argv = Capture.recordingCommand("/g", "/o.mp4", { mic: mic, monitor: monitor })

    assert.ok(!argv[2].includes("pwned"))
    assert.deepEqual(argv.slice(6), ["--audio=" + mic, "--audio=" + monitor])
})

test("capture adds the mouse flag as an argument", () => {
    const argv = Capture.recordingCommand("/g", "/o.mp4", { mouse: true })
    assert.equal(argv[argv.length - 1], "-C")
})

test("screenshot copy keeps the image path as one argument", () => {
    const path = "/tmp/shot with space.png"
    assert.deepEqual(
        Capture.screenshotCopyCommand(path),
        ["sh", "-c", 'wl-copy --type image/png < "$1"', "quickmuse-capture", path]
    )
})
