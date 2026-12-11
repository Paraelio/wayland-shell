import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Sddm = require("../../src/lib/sddm.js")

const METADATA = `[SddmGreeterTheme]
Name=Amadeus
Description=Amadeus SDDM Theme
Author=Caetano Gonçalves
Version=1.0.0
Type=sddm-theme
Theme-Id=amadeus
MainScript=Main.qml
ConfigFile=theme.conf
Screenshot=preview.png
QtVersion=6
`

function theme(overrides = {}) {
    return Sddm.buildTheme({
        source: "system",
        baseDir: "/usr/share/sddm/themes",
        path: "/usr/share/sddm/themes/amadeus",
        metadataText: METADATA,
        manifest: ["Main.qml", "theme.conf", "preview.png", "src/Clock.qml"],
        ...overrides
    })
}

test("metadata.desktop is parsed from the current SddmGreeterTheme group", () => {
    const values = Sddm.metadataValues(METADATA)
    assert.equal(values.present, true)
    assert.equal(values.name, "Amadeus")
    assert.equal(values.author, "Caetano Gonçalves")
    assert.equal(values.themeId, "amadeus")
    assert.equal(values.mainScript, "Main.qml")
    assert.equal(values.configFile, "theme.conf")
    assert.equal(values.screenshot, "preview.png")
    assert.equal(values.qtVersion, "6")
})

test("legacy Sddm and top-level groups are accepted as fallbacks", () => {
    const legacy = Sddm.metadataValues("[Sddm]\nName=Legacy\nMainScript=Main.qml\n")
    assert.equal(legacy.name, "Legacy")

    const top = Sddm.metadataValues("Name=Top\nAuthor=Someone\n")
    assert.equal(top.name, "Top")
    assert.equal(top.author, "Someone")

    const merged = Sddm.metadataValues(
        "Name=Top\n[Sddm]\nAuthor=Legacy\n[SddmGreeterTheme]\nVersion=2\n"
    )
    assert.equal(merged.name, "Top")
    assert.equal(merged.author, "Legacy")
    assert.equal(merged.version, "2")
})

test("desktop values decode the documented escapes", () => {
    const values = Sddm.metadataValues("[Sddm]\nName=A\\sB\nDescription=Line\\nTwo\n")
    assert.equal(values.name, "A B")
    assert.equal(values.description, "Line\nTwo")
})

test("a theme without metadata.desktop still lists with a fallback name", () => {
    const result = theme({
        path: "/usr/share/sddm/themes/plain",
        metadataText: "",
        manifest: ["Main.qml", "preview.png"]
    })
    assert.equal(result.name, "plain")
    assert.equal(result.hasMetadata, false)
    assert.equal(result.valid, true)
    assert.ok(result.warnings.some((warning) => warning.includes("metadata.desktop is missing")))
    assert.deepEqual(result.screenshotCandidates, ["preview.png"])
})

test("conventional screenshots are used when Screenshot is missing", () => {
    const result = theme({
        metadataText: "[SddmGreeterTheme]\nName=NoShot\nMainScript=Main.qml\n",
        manifest: ["Main.qml", "screenshot.jpg"]
    })
    assert.equal(result.valid, true)
    assert.deepEqual(result.screenshotCandidates, ["screenshot.jpg"])
    assert.ok(!result.warnings.some((warning) => warning.includes("No preview image")))
})

test("the declared screenshot is preferred and a missing one falls back", () => {
    const result = theme({
        metadataText: "[SddmGreeterTheme]\nMainScript=Main.qml\nScreenshot=shot.png\n",
        manifest: ["Main.qml", "preview.jpg"]
    })
    assert.deepEqual(result.screenshotCandidates, ["shot.png", "preview.jpg"])
    assert.ok(result.warnings.some((warning) => warning.includes("Screenshot \"shot.png\" is missing")))
})

test("a missing preview is a warning, not a broken or invalid theme", () => {
    const result = theme({
        metadataText: "[SddmGreeterTheme]\nMainScript=Main.qml\n",
        manifest: ["Main.qml"]
    })
    assert.equal(result.valid, true)
    assert.deepEqual(result.screenshotCandidates, [])
    assert.ok(result.warnings.some((warning) => warning.includes("No preview image")))
})

test("a missing QML entry point invalidates the theme", () => {
    const result = theme({ manifest: ["theme.conf", "preview.png"] })
    assert.equal(result.mainExists, false)
    assert.equal(result.valid, false)
    assert.ok(result.warnings.some((warning) => warning.includes("QML entry point")))
})

test("a missing declared ConfigFile is reported without invalidating the theme", () => {
    const result = theme({ manifest: ["Main.qml", "preview.png"] })
    assert.equal(result.configExists, false)
    assert.equal(result.valid, true)
    assert.ok(result.warnings.some((warning) => warning.includes("ConfigFile")))
})

test("symlinks are absent from the find manifest and therefore rejected", () => {
    // find -type f does not follow symlinks, so a symlinked Main.qml never
    // reaches the manifest even when the target exists.
    const result = theme({ manifest: ["preview.png"] })
    assert.equal(result.valid, false)
    assert.equal(result.mainExists, false)
})

test("absolute, traversal and control-character declared paths are rejected", () => {
    for (const value of ["/etc/passwd", "../Main.qml", "a/../../b", "a\\b", "a\u0000b"]) {
        assert.equal(Sddm.normalizeRelPath(value), "", value)
    }
    assert.equal(Sddm.normalizeRelPath("./Main.qml"), "Main.qml")
    assert.equal(Sddm.normalizeRelPath("src//Clock.qml"), "src/Clock.qml")

    const result = theme({
        metadataText: "[SddmGreeterTheme]\nMainScript=../../Main.qml\nScreenshot=/etc/passwd\n",
        manifest: ["Main.qml"]
    })
    assert.equal(result.valid, false)
    assert.deepEqual(result.screenshotCandidates, [])
})

test("theme identifiers reject traversal, separators and empty names", () => {
    for (const value of ["", ".", "..", "../x", "a/b", "a\\b", "-x", "x y", "x\ny", "a".repeat(65)]) {
        assert.equal(Sddm.isSafeThemeId(value), false, value)
    }
    for (const value of ["amadeus", "Material-you-dark", "dog.samurai", "a_b-c.1"]) {
        assert.equal(Sddm.isSafeThemeId(value), true, value)
    }
})

test("absolute path normalization prevents escaping the root", () => {
    assert.equal(Sddm.normalizeAbsolutePath("/usr/share/sddm/themes/../themes/x"), "/usr/share/sddm/themes/x")
    assert.equal(Sddm.normalizeAbsolutePath("/../../etc"), "")
    assert.equal(Sddm.normalizeAbsolutePath("relative/x"), "")
    assert.equal(Sddm.isPathInside("/usr/share/sddm/themes/x", "/usr/share/sddm/themes"), true)
    assert.equal(Sddm.isPathInside("/usr/share/sddm/themesx", "/usr/share/sddm/themes"), false)
    assert.equal(Sddm.isPathInside("/etc", "/usr/share/sddm/themes"), false)
})

test("base64 metadata transport preserves UTF-8 and rejects malformed input", () => {
    assert.equal(Sddm.decodeBase64("T2zDoQ=="), "Olá")
    assert.equal(Sddm.decodeBase64(""), "")
    assert.equal(Sddm.decodeBase64("not base64"), "")
    assert.equal(Sddm.decodeBase64("T2zDoQ"), "")
})

test("configuration precedence follows vendor, /etc/sddm.conf.d and /etc/sddm.conf", () => {
    const files = [
        {path: "/usr/lib/sddm/sddm.conf.d/default.conf", text: "[Theme]\nCurrent=breeze\nThemeDir=/usr/share/sddm/themes\n"},
        {path: "/etc/sddm.conf.d/10-theme.conf", text: "[Theme]\nCurrent=amadeus\n"},
        {path: "/etc/sddm.conf.d/99-paraelio-shell.conf", text: "[Theme]\nCurrent=astronaut\n"},
        {path: "/etc/sddm.conf", text: "[Theme]\nThemeDir=/opt/themes\n"}
    ]
    const effective = Sddm.effectiveTheme(files)
    assert.equal(effective.current, "astronaut")
    assert.equal(effective.currentSource, "/etc/sddm.conf.d/99-paraelio-shell.conf")
    assert.equal(effective.themeDir, "/opt/themes")
    assert.equal(effective.themeDirSource, "/etc/sddm.conf")
})

test("files in the same directory are used in the supplied sorted order", () => {
    const files = [
        {path: "/etc/sddm.conf.d/20-a.conf", text: "[Theme]\nCurrent=first\n"},
        {path: "/etc/sddm.conf.d/50-b.conf", text: "[Theme]\nCurrent=second\n"}
    ]
    assert.equal(Sddm.effectiveTheme(files).current, "second")
})

test("a later configuration file is reported as a blocking conflict", () => {
    const files = [
        {path: "/usr/lib/sddm/sddm.conf.d/default.conf", text: "[Theme]\nCurrent=breeze\n"},
        {path: "/etc/sddm.conf", text: "[Theme]\nCurrent=old\nThemeDir=/opt/themes\n"}
    ]
    const conflicts = Sddm.blockingConflicts(files, "amadeus", "/usr/share/sddm/themes")
    assert.equal(conflicts.length, 2)
    assert.equal(conflicts[0].key, "Current")
    assert.equal(conflicts[0].path, "/etc/sddm.conf")
    assert.equal(conflicts[1].key, "ThemeDir")
})

test("a later file setting the same values is not a conflict", () => {
    const files = [
        {path: "/etc/sddm.conf.d/zz-same.conf", text: "[Theme]\nCurrent=amadeus\n"},
        {path: "/etc/sddm.conf", text: "[Theme]\nThemeDir=/usr/share/sddm/themes\n"}
    ]
    assert.deepEqual(Sddm.blockingConflicts(files, "amadeus", "/usr/share/sddm/themes"), [])
})

test("an overridden managed file is reported with the winning file", () => {
    const managed = "/etc/sddm.conf.d/99-paraelio-shell.conf"
    const files = [
        {path: managed, text: "[Theme]\nCurrent=amadeus\nThemeDir=/usr/share/sddm/themes\n"},
        {path: "/etc/sddm.conf.d/zz-local.conf", text: "[Theme]\nCurrent=local\n"},
        {path: "/etc/sddm.conf", text: "[Theme]\nCurrent=final\n"}
    ]
    const conflicts = Sddm.analyzeConflicts(files, managed)
    assert.equal(conflicts.length, 1)
    assert.equal(conflicts[0].key, "Current")
    assert.equal(conflicts[0].managedValue, "amadeus")
    assert.equal(conflicts[0].effectiveValue, "final")
    assert.equal(conflicts[0].winner, "/etc/sddm.conf")
    assert.deepEqual(conflicts[0].overrides.map((item) => item.path), ["/etc/sddm.conf.d/zz-local.conf", "/etc/sddm.conf"])
})

test("no conflict is reported when the managed file wins", () => {
    const managed = "/etc/sddm.conf.d/99-paraelio-shell.conf"
    const files = [
        {path: "/etc/sddm.conf", text: "[Theme]\nCurrent=old\n"},
        {path: managed, text: "[Theme]\nCurrent=amadeus\n"}
    ]
    assert.deepEqual(Sddm.analyzeConflicts(files, managed), [])
})

test("managed configuration preserves unrelated sections and keys", () => {
    const existing = `# local comments are kept
[General]
Numlock=on

[Theme]
Current=old
CursorTheme=breeze

[Users]
MaximumUid=60000
`
    const updated = Sddm.buildManagedConfig(existing, "amadeus", "/usr/share/sddm/themes")
    assert.match(updated, /# local comments are kept/)
    assert.match(updated, /Numlock=on/)
    assert.match(updated, /CursorTheme=breeze/)
    assert.match(updated, /MaximumUid=60000/)
    assert.match(updated, /Current=amadeus/)
    assert.match(updated, /ThemeDir=\/usr\/share\/sddm\/themes/)
    assert.doesNotMatch(updated, /Current=old/)
})

test("a new managed configuration contains only the managed section", () => {
    const created = Sddm.buildManagedConfig("", "amadeus", "/usr/share/sddm/themes")
    assert.equal(
        created,
        "# Managed by Paraelio Shell. Unrelated settings are preserved.\n[Theme]\nCurrent=amadeus\nThemeDir=/usr/share/sddm/themes\n"
    )
})

test("duplicate managed keys are collapsed to one effective value", () => {
    const updated = Sddm.buildManagedConfig("[Theme]\nCurrent=one\nCurrent=two\n", "three", "/themes")
    assert.equal(Sddm.themeSection(updated).Current, "three")
    assert.equal(updated.match(/Current=/g).length, 1)
})

test("helper responses are parsed and auth failures map to useful errors", () => {
    assert.deepEqual(Sddm.parseHelperOutput('{"ok":true,"command":"apply"}'), {
        ok: true,
        command: "apply"
    })
    assert.equal(Sddm.parseHelperOutput("").ok, false)
    assert.equal(Sddm.parseHelperOutput("not json").error.code, "invalid_json")
    assert.equal(Sddm.helperFailure(126, "", "").code, "auth_cancelled")
    assert.equal(Sddm.helperFailure(127, "", "").code, "auth_unavailable")
    assert.equal(
        Sddm.helperFailure(4, '{"ok":false,"error":{"code":"conflict","message":"blocked"}}', "").code,
        "conflict"
    )
})

test("preview arguments are structured and never use a shell", () => {
    assert.deepEqual(
        Sddm.previewArguments("/usr/share/sddm/themes/amadeus", "sddm-greeter-qt6"),
        ["sddm-greeter-qt6", "--test-mode", "--theme", "/usr/share/sddm/themes/amadeus"]
    )
    assert.deepEqual(Sddm.previewArguments("", "x"), [])
})

test("systems without SDDM expose no preview and an empty effective theme", () => {
    assert.equal(Sddm.resolvePreviewExecutable(false, false), "")
    assert.equal(Sddm.resolvePreviewExecutable(true, false), "sddm-greeter-qt6")
    assert.equal(Sddm.resolvePreviewExecutable(false, true), "sddm-greeter-qt5")
    const effective = Sddm.effectiveTheme([])
    assert.equal(effective.current, "")
    assert.equal(effective.themeDir, "")
    assert.equal(effective.currentSource, "")
})

test("system themes win over personal themes with the same id", () => {
    const system = theme({ source: "system" })
    const personal = theme({
        source: "personal",
        baseDir: "/home/user/.local/share/sddm/themes",
        path: "/home/user/.local/share/sddm/themes/amadeus"
    })
    const deduped = Sddm.dedupeThemes([personal, system])
    assert.equal(deduped.length, 1)
    assert.equal(deduped[0].source, "system")
    assert.ok(deduped[0].warnings.some((warning) => warning.includes("shadowed")))
})

test("the active theme sorts first, then system themes by name", () => {
    const list = [
        theme({ path: "/usr/share/sddm/themes/zeta", metadataText: "[Sddm]\nName=Zeta\n", manifest: ["Main.qml"] }),
        theme({ path: "/usr/share/sddm/themes/alpha", metadataText: "[Sddm]\nName=Alpha\n", manifest: ["Main.qml"] }),
        theme({ path: "/home/u/.themes/sddm/beta", source: "personal", metadataText: "[Sddm]\nName=Beta\n", manifest: ["Main.qml"] })
    ]
    const sorted = Sddm.sortThemes(list, "zeta")
    assert.deepEqual(sorted.map((item) => item.id), ["zeta", "alpha", "beta"])
})

test("theme scan records carry metadata base64 and a file manifest", () => {
    const metadata = "[SddmGreeterTheme]\nName=Olá\nMainScript=Main.qml\n"
    const encoded = Buffer.from(metadata, "utf8").toString("base64")
    const text = [
        "T", "system", "/usr/share/sddm/themes", "/usr/share/sddm/themes/ola", encoded
    ].join(Sddm.FIELD_SEPARATOR) + Sddm.RECORD_SEPARATOR
        + ["F", "Main.qml"].join(Sddm.FIELD_SEPARATOR) + Sddm.RECORD_SEPARATOR
        + ["F", "preview.png"].join(Sddm.FIELD_SEPARATOR) + Sddm.RECORD_SEPARATOR
        + ["T", "personal", "/home/u/.themes/sddm", "/home/u/.themes/sddm/mine", ""].join(Sddm.FIELD_SEPARATOR)
        + Sddm.RECORD_SEPARATOR
        + ["F", "Main.qml"].join(Sddm.FIELD_SEPARATOR) + Sddm.RECORD_SEPARATOR

    const themes = Sddm.parseThemeScan(text)
    assert.equal(themes.length, 2)
    assert.equal(themes[0].source, "system")
    assert.equal(themes[0].path, "/usr/share/sddm/themes/ola")
    assert.match(themes[0].metadataText, /Olá/)
    assert.deepEqual(themes[0].manifest, ["Main.qml", "preview.png"])
    assert.equal(themes[1].source, "personal")
    assert.equal(themes[1].metadataText, "")
    assert.deepEqual(themes[1].manifest, ["Main.qml"])
})

test("theme scan rejects records whose paths contain control characters", () => {
    const text = ["T", "system", "/usr/share/sddm/themes", "/usr/share/sddm/themes/a\u0001b", ""]
        .join(Sddm.FIELD_SEPARATOR)
    assert.deepEqual(Sddm.parseThemeScan(text), [])
})

test("configuration scan keeps precedence order and decodes values", () => {
    const first = "[Theme]\nCurrent=amadeus\n"
    const second = "[Theme]\nCurrent=final\nThemeDir=/opt/themes\n"
    const text = ["C", "/usr/lib/sddm/sddm.conf.d/default.conf", Buffer.from(first).toString("base64")].join(Sddm.FIELD_SEPARATOR)
        + Sddm.RECORD_SEPARATOR
        + ["C", "/etc/sddm.conf", Buffer.from(second).toString("base64")].join(Sddm.FIELD_SEPARATOR)
        + Sddm.RECORD_SEPARATOR

    const files = Sddm.parseConfigScan(text)
    assert.deepEqual(files, [
        {path: "/usr/lib/sddm/sddm.conf.d/default.conf", text: first},
        {path: "/etc/sddm.conf", text: second}
    ])
    assert.equal(Sddm.effectiveTheme(files).current, "final")
})

test("scan specs keep the system directory first and skip empty entries", () => {
    assert.deepEqual(
        Sddm.scanSpecs("/usr/share/sddm/themes", ["", "/home/u/.themes/sddm", null]),
        ["system:/usr/share/sddm/themes", "personal:/home/u/.themes/sddm"]
    )
    assert.deepEqual(Sddm.scanSpecs("", []), [])
})

test("a greeter executable is chosen without assuming Qt 6", () => {
    assert.equal(Sddm.resolvePreviewExecutable(true, true), "sddm-greeter-qt6")
    assert.equal(Sddm.resolvePreviewExecutable(false, true), "sddm-greeter-qt5")
    assert.equal(Sddm.resolvePreviewExecutable(false, false), "")
})

test("arrow navigation stays inside grid rows and list edges", () => {
    // Five items in two columns:
    //   0 1
    //   2 3
    //   4
    assert.equal(Sddm.gridNeighbor(0, 1, 0, 2, 5), 1)
    assert.equal(Sddm.gridNeighbor(1, 1, 0, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(1, -1, 0, 2, 5), 0)
    assert.equal(Sddm.gridNeighbor(0, -1, 0, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(0, 0, 1, 2, 5), 2)
    assert.equal(Sddm.gridNeighbor(2, 0, 1, 2, 5), 4)
    assert.equal(Sddm.gridNeighbor(4, 0, 1, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(0, 0, -1, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(4, 1, 0, 2, 5), -1)
})

test("arrow navigation rejects invalid indexes and column counts", () => {
    assert.equal(Sddm.gridNeighbor(-1, 0, 1, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(5, 0, 1, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(0, 0, 1, 0, 5), -1)
    assert.equal(Sddm.gridNeighbor(0, 0, 0, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(0.5, 1, 0, 2, 5), -1)
    assert.equal(Sddm.gridNeighbor(0, 0, 1, 2, 0), -1)
})
