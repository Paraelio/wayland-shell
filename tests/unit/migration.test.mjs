import test from "node:test"
import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import {
    existsSync,
    mkdirSync,
    mkdtempSync,
    readFileSync,
    readlinkSync,
    rmSync,
    symlinkSync,
    writeFileSync
} from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const here = dirname(fileURLToPath(import.meta.url))
const script = join(here, "../../scripts/migrate-user-data.sh")

function fixture() {
    const root = mkdtempSync(join(tmpdir(), "paraelio-shell-migration-"))
    const dirs = {
        root,
        config: join(root, "config"),
        state: join(root, "state"),
        cache: join(root, "cache"),
        data: join(root, "data")
    }
    const env = {
        PATH: process.env.PATH,
        HOME: root,
        XDG_CONFIG_HOME: dirs.config,
        XDG_STATE_HOME: dirs.state,
        XDG_CACHE_HOME: dirs.cache,
        XDG_DATA_HOME: dirs.data
    }
    return { dirs, env }
}

function run(env, ...args) {
    return spawnSync("bash", [script, ...args], {
        env,
        encoding: "utf8"
    })
}

function legacy(dirs, kind, relative = "") {
    const path = join(dirs[kind], "quickmuse", relative)
    mkdirSync(dirname(path), { recursive: true })
    return path
}

function current(dirs, kind, relative = "") {
    return join(dirs[kind], "paraelio-shell", relative)
}

function write(path, content) {
    mkdirSync(dirname(path), { recursive: true })
    writeFileSync(path, content)
}

test("a fresh installation does not create directories", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    const result = run(env)
    assert.equal(result.status, 0, result.stderr)
    assert.match(result.stdout, /nothing to migrate/)
    assert.equal(existsSync(current(dirs, "config")), false)
    assert.equal(existsSync(current(dirs, "state")), false)
    assert.equal(existsSync(current(dirs, "cache")), false)
    assert.equal(existsSync(current(dirs, "data")), false)
})

test("copies config, state, cache and data without deleting legacy files", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    const config = '{"wallpaper":{"applyCommand":"swww img \\"$1\\""}}'
    write(legacy(dirs, "config", "config.json"), config)
    write(legacy(dirs, "state", "wallpaper.json"), '{"path":"/pictures/wall.png"}')
    write(legacy(dirs, "cache", "clipboard/1.png"), "image")
    write(legacy(dirs, "data", "notes.txt"), "data")

    const result = run(env)
    assert.equal(result.status, 0, result.stderr)
    assert.match(result.stdout, /copied config\//)
    assert.match(result.stdout, /copied state\//)

    assert.equal(readFileSync(current(dirs, "config", "config.json"), "utf8"), config)
    assert.equal(
        readFileSync(current(dirs, "state", "wallpaper.json"), "utf8"),
        '{"path":"/pictures/wall.png"}'
    )
    assert.equal(readFileSync(current(dirs, "cache", "clipboard/1.png"), "utf8"), "image")
    assert.equal(readFileSync(current(dirs, "data", "notes.txt"), "utf8"), "data")

    // Legacy data stays in place as a recovery source.
    assert.equal(readFileSync(legacy(dirs, "config", "config.json"), "utf8"), config)
    assert.equal(readFileSync(legacy(dirs, "state", "wallpaper.json"), "utf8"),
                 '{"path":"/pictures/wall.png"}')

    const log = readFileSync(current(dirs, "state", "migration.log"), "utf8")
    assert.match(log, /copied config\//)
    assert.match(log, /copied state\//)
})

test("existing destination values are never overwritten", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    write(legacy(dirs, "config", "config.json"), "legacy")
    write(current(dirs, "config", "config.json"), "destination")

    const result = run(env)
    assert.equal(result.status, 0, result.stderr)
    assert.equal(readFileSync(current(dirs, "config", "config.json"), "utf8"), "destination")
    assert.equal(readFileSync(legacy(dirs, "config", "config.json"), "utf8"), "legacy")

    const log = readFileSync(current(dirs, "state", "migration.log"), "utf8")
    assert.match(log, /conflict: kept existing config\/config\.json/)
})

test("merges missing entries inside an existing destination directory", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    write(legacy(dirs, "cache", "clipboard/1.png"), "one")
    write(legacy(dirs, "cache", "clipboard/2.png"), "two")
    write(current(dirs, "cache", "clipboard/1.png"), "local")

    const result = run(env)
    assert.equal(result.status, 0, result.stderr)
    assert.equal(readFileSync(current(dirs, "cache", "clipboard/1.png"), "utf8"), "local")
    assert.equal(readFileSync(current(dirs, "cache", "clipboard/2.png"), "utf8"), "two")
    assert.match(result.stderr, /conflict: kept existing cache\/clipboard\/1\.png/)
})

test("a second run is idempotent", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    write(legacy(dirs, "config", "config.json"), "same")
    write(legacy(dirs, "state", "wallpaper.json"), "same")

    const first = run(env)
    assert.equal(first.status, 0, first.stderr)
    assert.match(first.stdout, /migration complete: 2 copied/)

    const second = run(env)
    assert.equal(second.status, 0, second.stderr)
    assert.match(second.stdout, /nothing to migrate/)
    assert.equal(readFileSync(current(dirs, "config", "config.json"), "utf8"), "same")
})

test("--dry-run reports the plan without writing", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    write(legacy(dirs, "config", "config.json"), "legacy")

    const result = run(env, "--dry-run")
    assert.equal(result.status, 0, result.stderr)
    assert.match(result.stdout, /would copy config\//)
    assert.equal(existsSync(current(dirs, "config")), false)
    assert.equal(existsSync(join(dirs.state, "paraelio-shell", "migration.log")), false)
})

test("preserves symlinks and relative links", (t) => {
    const { dirs, env } = fixture()
    t.after(() => rmSync(dirs.root, { recursive: true, force: true }))

    const target = legacy(dirs, "config", "real.json")
    write(target, "{}")
    symlinkSync("real.json", legacy(dirs, "config", "link.json"))

    const result = run(env)
    assert.equal(result.status, 0, result.stderr)
    assert.equal(readlinkSync(current(dirs, "config", "link.json")), "real.json")
    assert.equal(readFileSync(current(dirs, "config", "real.json"), "utf8"), "{}")
})
