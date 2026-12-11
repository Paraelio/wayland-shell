import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Config = require("../../src/lib/config.js")

test("defaults are stable and versioned", () => {
    const value = Config.defaults()
    assert.equal(value.version, Config.CONFIG_VERSION)
    assert.equal(value.modules.apiHub, true)
    assert.equal(value.modules.freeGames, false)
    assert.equal(value.modules.arxiv, false)
    assert.equal(value.modules.euler, false)
    assert.equal(value.modules.cava, "auto")
    assert.equal(value.theme.fontScale, 1.25)
    assert.equal(value.launcher.maxHistory, 200)
    assert.equal(value.notifications.expireTimeout, 8000)
    assert.equal(value.notifications.maxToasts, 3)
    assert.equal(value.notifications.historyLimit, 100)
    assert.equal(value.notifications.animationDuration, 180)
    assert.equal(value.sddm.enabled, "auto")
    assert.deepEqual(value.sddm.themeDirectories, [])
})

test("notification settings validate, round and clamp their ranges", () => {
    const accepted = Config.validate({
        notifications: {
            expireTimeout: 12000,
            maxToasts: 5,
            historyLimit: 250,
            animationDuration: 300
        }
    })
    assert.deepEqual(accepted.errors, [])
    assert.equal(accepted.value.notifications.expireTimeout, 12000)
    assert.equal(accepted.value.notifications.maxToasts, 5)
    assert.equal(accepted.value.notifications.historyLimit, 250)
    assert.equal(accepted.value.notifications.animationDuration, 300)

    const clamped = Config.validate({
        notifications: {
            expireTimeout: 90000,
            maxToasts: 20,
            historyLimit: -5
        }
    })
    assert.equal(clamped.value.notifications.expireTimeout, 60000)
    assert.equal(clamped.value.notifications.maxToasts, 10)
    assert.equal(clamped.value.notifications.historyLimit, 0)
    assert.equal(clamped.errors.length, 3)

    const rounded = Config.validate({
        notifications: { expireTimeout: 1500.4, maxToasts: 2.6 }
    })
    assert.equal(rounded.value.notifications.expireTimeout, 1500)
    assert.equal(rounded.value.notifications.maxToasts, 3)

    const invalidDuration = Config.validate({
        notifications: { animationDuration: 5001 }
    })
    assert.equal(invalidDuration.value.notifications.animationDuration, 180)
    assert.equal(invalidDuration.errors.length, 1)
})

test("empty input returns defaults without errors", () => {
    for (const input of [undefined, null, ""]) {
        const result = Config.validate(input)
        assert.deepEqual(result.errors, [])
        assert.deepEqual(result.value, Config.defaults())
    }
})

test("sddm settings validate, trim, de-duplicate and bound the directory list", () => {
    const accepted = Config.validate({
        sddm: {
            enabled: true,
            themeDirectories: ["~/themes/sddm", " /opt/sddm-themes ", "~/themes/sddm", ""]
        }
    })
    assert.equal(accepted.value.sddm.enabled, true)
    assert.deepEqual(accepted.value.sddm.themeDirectories, ["~/themes/sddm", "/opt/sddm-themes"])
    assert.equal(accepted.errors.length, 1)

    const invalid = Config.validate({
        sddm: { enabled: "sometimes", themeDirectories: "nope" }
    })
    assert.equal(invalid.value.sddm.enabled, "auto")
    assert.deepEqual(invalid.value.sddm.themeDirectories, [])
    assert.equal(invalid.errors.length, 2)

    const tooMany = Config.validate({
        sddm: { themeDirectories: Array.from({ length: 20 }, (_, index) => "/t/" + index) }
    })
    assert.equal(tooMany.value.sddm.themeDirectories.length, 16)
    assert.equal(tooMany.errors.length, 1)
})

test("wallpaper command phase defaults to the transition and rejects unknown values", () => {
    assert.equal(Config.defaults().wallpaper.applyCommandPhase, "transition")

    const explicit = Config.validate({ wallpaper: { applyCommandPhase: "display" } })
    assert.equal(explicit.value.wallpaper.applyCommandPhase, "display")
    assert.deepEqual(explicit.errors, [])

    const invalid = Config.validate({ wallpaper: { applyCommandPhase: "later" } })
    assert.equal(invalid.value.wallpaper.applyCommandPhase, "transition")
    assert.equal(invalid.errors.length, 1)
})

test("transition durations default, accept 0..5000 and reject invalid values", () => {
    const defaults = Config.defaults()
    assert.equal(defaults.theme.transitionDuration, 500)
    assert.equal(defaults.wallpaper.transitionDuration, 720)

    const accepted = Config.validate({
        theme: { transitionDuration: 0 },
        wallpaper: { transitionDuration: 5000 }
    })
    assert.equal(accepted.value.theme.transitionDuration, 0)
    assert.equal(accepted.value.wallpaper.transitionDuration, 5000)
    assert.deepEqual(accepted.errors, [])

    for (const invalid of [-1, 5001, 720.5, "720", true]) {
        const result = Config.validate({
            theme: { transitionDuration: invalid },
            wallpaper: { transitionDuration: invalid }
        })
        assert.equal(result.value.theme.transitionDuration, 500)
        assert.equal(result.value.wallpaper.transitionDuration, 720)
        assert.equal(result.errors.length, 2)
    }
})

test("invalid types fall back and are reported", () => {
    const result = Config.validate({
        theme: { fontScale: "big", barScale: true },
        modules: { clipboard: "sometimes" },
        launcher: { maxHistory: "many" }
    })
    assert.equal(result.value.theme.fontScale, 1.25)
    assert.equal(result.value.theme.barScale, 1.25)
    assert.equal(result.value.modules.clipboard, "auto")
    assert.equal(result.value.launcher.maxHistory, 200)
    assert.equal(result.errors.length, 4)
})

test("numbers are clamped to the documented range", () => {
    const result = Config.validate({ theme: { fontScale: 9, barScale: 0.1 } })
    assert.equal(result.value.theme.fontScale, 2.0)
    assert.equal(result.value.theme.barScale, 0.75)
    assert.equal(result.errors.length, 2)
})

test("auto module values are preserved", () => {
    const result = Config.validate({
        modules: { cava: "auto", clipboard: false, capture: true }
    })
    assert.equal(result.value.modules.cava, "auto")
    assert.equal(result.value.modules.clipboard, false)
    assert.equal(result.value.modules.capture, true)
})

test("API hub modules are opt-in booleans", () => {
    const enabled = Config.validate({
        modules: { freeGames: true, arxiv: true, euler: true }
    })
    assert.equal(enabled.value.modules.freeGames, true)
    assert.equal(enabled.value.modules.arxiv, true)
    assert.equal(enabled.value.modules.euler, true)
    assert.deepEqual(enabled.errors, [])

    const invalid = Config.validate({ modules: { freeGames: "auto" } })
    assert.equal(invalid.value.modules.freeGames, false)
    assert.equal(invalid.errors.length, 1)
})

test("unknown keys are reported but do not break validation", () => {
    const result = Config.validate({
        theme: { fontScale: 1.0, neon: true },
        surprise: 1
    })
    assert.equal(result.value.theme.fontScale, 1.0)
    assert.ok(result.errors.some(message => message.includes("theme.neon")))
    assert.ok(result.errors.some(message => message.includes("surprise")))
})

test("paths honour XDG variables and HOME fallbacks", () => {
    const xdg = Config.paths({
        HOME: "/home/ada",
        XDG_CONFIG_HOME: "/cfg",
        XDG_STATE_HOME: "/state",
        XDG_CACHE_HOME: "/cache",
        XDG_RUNTIME_DIR: "/run/user/1000",
        XDG_PICTURES_DIR: "/pics",
        XDG_VIDEOS_DIR: "/vids"
    })
    assert.equal(xdg.configFile, "/cfg/paraelio-shell/config.json")
    assert.equal(xdg.stateDir, "/state/paraelio-shell")
    assert.equal(xdg.cacheDir, "/cache/paraelio-shell")
    assert.equal(xdg.runtimeDir, "/run/user/1000/paraelio-shell")
    assert.equal(xdg.picturesDir, "/pics")
    assert.equal(xdg.videosDir, "/vids")

    const home = Config.paths({ HOME: "/home/ada" })
    assert.equal(home.configFile, "/home/ada/.config/paraelio-shell/config.json")
    assert.equal(home.stateDir, "/home/ada/.local/state/paraelio-shell")
    assert.equal(home.cacheDir, "/home/ada/.cache/paraelio-shell")
    assert.equal(home.runtimeDir, "")
    assert.equal(home.picturesDir, "/home/ada/Pictures")
    assert.equal(home.videosDir, "/home/ada/Videos")
})

test("expandPath expands ~ and environment variables", () => {
    const env = { HOME: "/home/ada", XDG_CACHE_HOME: "/cache" }
    assert.equal(Config.expandPath("~/Pictures", env), "/home/ada/Pictures")
    assert.equal(Config.expandPath("$XDG_CACHE_HOME/wall", env), "/cache/wall")
    assert.equal(Config.expandPath("${XDG_CACHE_HOME}/wall", env), "/cache/wall")
    assert.equal(Config.expandPath("", env), "")
})

test("merge is recursive and does not mutate its inputs", () => {
    const base = { a: { b: 1, c: 2 }, d: 3 }
    const merged = Config.merge(base, { a: { c: 9 } })
    assert.deepEqual(merged, { a: { b: 1, c: 9 }, d: 3 })
    assert.deepEqual(base, { a: { b: 1, c: 2 }, d: 3 })
})
