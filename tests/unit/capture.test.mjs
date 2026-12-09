import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Capture = require("../../src/lib/capture.js")

test("capture passes geometry, output and fallback file as arguments", () => {
    const argv = Capture.recordingCommand({
        geometry: "200x150+100+100",
        outputPath: "/home/user/Videos/paraelio-shell 'quote'.mp4",
        geometryFile: "/run/user/1000/paraelio-shell/geometry file"
    })
    assert.equal(argv[0], "sh")
    assert.equal(argv[1], "-c")
    assert.ok(!argv[2].includes("200x150"))
    assert.ok(!argv[2].includes("quote"))
    assert.equal(argv[4], "200x150+100+100")
    assert.equal(argv[5], "/home/user/Videos/paraelio-shell 'quote'.mp4")
    assert.equal(argv[6], "/run/user/1000/paraelio-shell/geometry file")
})

test("capture never interpolates audio device names into the script", () => {
    const mic = 'mic$(touch /tmp/pwned)'
    const monitor = 'monitor"; touch /tmp/pwned; "'
    const argv = Capture.recordingCommand({
        geometry: "/g",
        outputPath: "/o.mp4",
        mic: mic,
        monitor: monitor
    })

    assert.ok(!argv[2].includes("pwned"))
    assert.deepEqual(argv.slice(7), ["--audio=" + mic, "--audio=" + monitor])
})

test("capture adds the mouse flag as an argument", () => {
    const argv = Capture.recordingCommand({ geometry: "/g", outputPath: "/o.mp4", mouse: true })
    assert.equal(argv[argv.length - 1], "-C")
})

test("screenshot copy keeps the image path as one argument", () => {
    const path = "/tmp/shot with space.png"
    assert.deepEqual(
        Capture.screenshotCopyCommand(path),
        ["sh", "-c", 'wl-copy --type image/png < "$1"', "paraelio-shell-capture", path]
    )
})
