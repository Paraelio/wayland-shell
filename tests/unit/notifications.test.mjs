import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Notifications = require("../../src/lib/notifications.js")

function record(overrides) {
    return Object.assign({
        id: 1,
        appName: "App",
        appIcon: "",
        summary: "Summary",
        body: "Body",
        urgency: Notifications.URGENCY.NORMAL,
        image: "",
        actions: [],
        notification: null,
        timestamp: 1000,
        timeoutMs: 5000,
        expiresAt: 6000,
        paused: false,
        remainingMs: 0,
        resident: false,
        transient: false,
        live: true,
        showToast: true
    }, overrides || {})
}

test("expire timeout follows the Freedesktop seconds convention", () => {
    assert.equal(Notifications.resolveExpireTimeout(3, Notifications.URGENCY.NORMAL, 8000), 3000)
    assert.equal(Notifications.resolveExpireTimeout(0, Notifications.URGENCY.NORMAL, 8000), 0)
    assert.equal(Notifications.resolveExpireTimeout(-1, Notifications.URGENCY.NORMAL, 8000), 8000)
    assert.equal(Notifications.resolveExpireTimeout(-1, Notifications.URGENCY.LOW, 8000), 4800)
    assert.equal(Notifications.resolveExpireTimeout(-1, Notifications.URGENCY.CRITICAL, 8000), 0)
    assert.equal(Notifications.resolveExpireTimeout(undefined, Notifications.URGENCY.NORMAL, 5000), 5000)
    assert.equal(Notifications.resolveExpireTimeout(1.5, Notifications.URGENCY.NORMAL, 8000), 1500)
})

test("expiresAt only adds a deadline for positive timeouts", () => {
    assert.equal(Notifications.expiresAt(1000, 5000), 6000)
    assert.equal(Notifications.expiresAt(1000, 0), 0)
    assert.equal(Notifications.isExpired(record({ expiresAt: 6000 }), 5999), false)
    assert.equal(Notifications.isExpired(record({ expiresAt: 6000 }), 6000), true)
    assert.equal(Notifications.isExpired(record({ expiresAt: 6000, live: false }), 7000), false)
})

test("pause freezes the remaining time and resume restores it", () => {
    const original = record({ expiresAt: 6000 })
    const paused = Notifications.pause(original, 4500)
    assert.notEqual(paused, original)
    assert.equal(paused.paused, true)
    assert.equal(paused.remainingMs, 1500)
    assert.equal(paused.expiresAt, 0)

    const stillPaused = Notifications.pause(paused, 5000)
    assert.equal(stillPaused, paused)

    const resumed = Notifications.resume(paused, 10000)
    assert.equal(resumed.paused, false)
    assert.equal(resumed.expiresAt, 11500)
    assert.equal(resumed.remainingMs, 0)
    assert.equal(Notifications.resume(resumed, 12000), resumed)
})

test("upsert deduplicates by id and moves the update to the newest position", () => {
    const first = record({ id: 1, summary: "one" })
    const second = record({ id: 2, summary: "two" })
    const updated = record({ id: 1, summary: "updated" })

    const list = Notifications.upsert(Notifications.upsert([], first), second)
    const result = Notifications.upsert(list, updated)

    assert.equal(result.length, 2)
    assert.equal(result[0].id, 1)
    assert.equal(result[0].summary, "updated")
    assert.equal(result[1].id, 2)
})

test("remove, archive and replace keep the expected record shape", () => {
    const first = record({ id: 1 })
    const second = record({ id: 2 })
    const list = [first, second]

    assert.deepEqual(Notifications.removeById(list, 1).map(item => item.id), [2])
    assert.deepEqual(Notifications.removeById(undefined, 1), [])

    const archived = Notifications.archive(first)
    assert.equal(archived.live, false)
    assert.equal(archived.showToast, false)
    assert.equal(archived.expiresAt, 0)
    assert.deepEqual(archived.actions, [])
    assert.equal(archived.notification, null)
    assert.equal(first.live, true)

    const replaced = Notifications.replaceById(list, record({ id: 2, summary: "new" }))
    assert.deepEqual(replaced.map(item => item.id), [1, 2])
    assert.equal(replaced[1].summary, "new")
})

test("history trimming keeps live records and bounds archived ones", () => {
    const live = record({ id: 1, live: true })
    const first = record({ id: 2, live: false })
    const second = record({ id: 3, live: false })

    assert.deepEqual(
        Notifications.trimHistory([live, first, second], 1).map(item => item.id),
        [1, 2])
    assert.deepEqual(
        Notifications.trimHistory([live, first, second], 0).map(item => item.id),
        [1])
    assert.deepEqual(Notifications.trimHistory(undefined, 3), [])
})

test("visible toasts respect the limit, liveness and DND flag", () => {
    const list = [
        record({ id: 1 }),
        record({ id: 2, showToast: false }),
        record({ id: 3 }),
        record({ id: 4 }),
        record({ id: 5, live: false })
    ]
    assert.deepEqual(Notifications.visibleToasts(list, 2).map(item => item.id), [1, 3])
    assert.deepEqual(Notifications.visibleToasts(list, 0), [])
    assert.deepEqual(Notifications.visibleToasts(undefined, 3), [])
})

test("grouping orders apps by latest notification and collects metadata", () => {
    const list = [
        record({ id: 1, appName: "Mail", timestamp: 10, appIcon: "mail" }),
        record({ id: 2, appName: "Chat", timestamp: 30, urgency: Notifications.URGENCY.CRITICAL }),
        record({ id: 3, appName: "Mail", timestamp: 20 }),
        record({ id: 4, appName: "  ", timestamp: 5 })
    ]
    const groups = Notifications.groupByApp(list.concat([
        record({ id: 5, appName: "__proto__", timestamp: 1 })
    ]))

    assert.deepEqual(groups.map(group => group.key), ["Chat", "Mail", "Notification", "__proto__"])
    const mail = groups.find(group => group.key === "Mail")
    assert.equal(mail.count, 2)
    assert.equal(mail.latest, 20)
    assert.equal(mail.appIcon, "mail")
    assert.equal(groups[0].hasCritical, true)
    assert.equal(groups[0].appIcon, "")
})

test("action lookup separates the default action", () => {
    const actions = [
        { identifier: "default", text: "Open" },
        { identifier: "reply", text: "Reply" }
    ]
    assert.equal(Notifications.defaultAction(actions).text, "Open")
    assert.deepEqual(
        Notifications.nonDefaultActions(actions).map(action => action.identifier),
        ["reply"])
    assert.equal(Notifications.findAction(actions, "missing"), null)
    assert.deepEqual(Notifications.nonDefaultActions(undefined), [])
})

test("timestamps are relative and deterministic", () => {
    const now = new Date(2026, 0, 10, 12, 0, 0).getTime()
    const older = new Date(2026, 0, 10, 11, 55, 0).getTime()
    const olderHours = new Date(2026, 0, 10, 9, 0, 0).getTime()
    const twoDaysAgo = new Date(2026, 0, 8, 14, 32, 0).getTime()
    const longAgo = new Date(2025, 11, 1, 8, 5, 0).getTime()
    const day = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][new Date(twoDaysAgo).getDay()]

    assert.equal(Notifications.formatTimestamp(undefined, now), "")
    assert.equal(Notifications.formatTimestamp(now - 30000, now), "now")
    assert.equal(Notifications.formatTimestamp(older, now), "5m")
    assert.equal(Notifications.formatTimestamp(olderHours, now), "3h")
    assert.equal(Notifications.formatTimestamp(twoDaysAgo, now), day + " 14:32")
    assert.equal(Notifications.formatTimestamp(longAgo, now), "2025-12-01")
})

// QML sequences (QVariantList and QList<QObject*>) are array-like rather than
// real JS arrays, so the helpers must not rely on Array.isArray.
function arrayLike(items) {
    const value = { length: items.length }
    items.forEach((item, index) => {
        value[index] = item
    })
    return value
}

test("image sources prefer loadable URI hints over icon lookups", () => {
    assert.equal(
        Notifications.imageSource({ "image-path": "https://example.test/a.png" }, "image://icon/x"),
        "https://example.test/a.png")
    assert.equal(
        Notifications.imageSource({ "image_path": "file:///tmp/a.png" }, "image://icon/x"),
        "file:///tmp/a.png")
    assert.equal(
        Notifications.imageSource({ "image-path": "firefox" }, "image://icon/firefox"),
        "image://icon/firefox")
    assert.equal(
        Notifications.imageSource({}, "image://qsimage/1/0"),
        "image://qsimage/1/0")
    assert.equal(Notifications.imageSource(undefined, undefined), "")
})

test("helpers accept QML array-like sequences", () => {
    const first = record({ id: 1 })
    const second = record({ id: 2 })
    const actions = arrayLike([
        { identifier: "default", text: "Open" },
        { identifier: "reply", text: "Reply" }
    ])

    assert.equal(Notifications.findById(arrayLike([first, second]), 2), second)
    assert.deepEqual(Notifications.upsert(arrayLike([first]), second).map(item => item.id), [2, 1])
    assert.deepEqual(Notifications.removeById(arrayLike([first, second]), 1).map(item => item.id), [2])
    assert.deepEqual(
        Notifications.trimHistory(arrayLike([record({ id: 3, live: false })]), 0),
        [])
    assert.deepEqual(Notifications.visibleToasts(arrayLike([first, second]), 1).map(item => item.id), [1])
    assert.deepEqual(Notifications.groupByApp(arrayLike([first, second])).map(group => group.count), [2])
    assert.equal(Notifications.defaultAction(actions).text, "Open")
    assert.deepEqual(
        Notifications.nonDefaultActions(actions).map(action => action.identifier),
        ["reply"])
    assert.equal(Notifications.findAction(actions, "reply").text, "Reply")
})
