import test from "node:test"
import assert from "node:assert/strict"
import { createRequire } from "node:module"

const require = createRequire(import.meta.url)
const Http = require("../../src/lib/http.js")

function fakeFactory(behavior) {
    return function() {
        return {
            readyState: 0,
            status: 0,
            responseText: "",
            aborted: false,
            open(method, url) { this.method = method; this.url = url },
            send() {
                if (behavior === "timeout") { this.ontimeout(); return }
                if (behavior === "error") { this.onerror(); return }
                this.readyState = 4
                this.status = behavior.status
                this.responseText = behavior.body || ""
                this.onreadystatechange()
            },
            abort() { this.aborted = true }
        }
    }
}

test("http.get delivers a successful body and status", () => {
    let result = null
    Http.get("https://example.test/ok", {
        onSuccess: (body, status) => { result = { body, status } },
        onError: () => assert.fail("should not fail")
    }, fakeFactory({ status: 200, body: "hello" }))
    assert.deepEqual(result, { body: "hello", status: 200 })
})

test("http.get reports non-2xx responses", () => {
    let error = null
    Http.get("https://example.test/500", {
        onSuccess: () => assert.fail("should not succeed"),
        onError: (message, status) => { error = { message, status } }
    }, fakeFactory({ status: 500, body: "boom" }))
    assert.equal(error.status, 500)
    assert.match(error.message, /HTTP 500/)
})

test("http.get reports timeouts and network errors", () => {
    for (const kind of ["timeout", "error"]) {
        let message = ""
        Http.get("https://example.test/fail", {
            onSuccess: () => assert.fail("should not succeed"),
            onError: (m) => { message = m }
        }, fakeFactory(kind))
        assert.ok(message.length > 0, kind)
    }
})

test("http.get abort prevents a later callback", () => {
    let called = false
    const handle = Http.get("https://example.test/slow", {
        onSuccess: () => { called = true },
        onError: () => { called = true }
    }, () => ({
        readyState: 0,
        open() {},
        send() {},
        abort() {}
    }))
    handle.abort()
    assert.equal(called, false)
})

function sequenceFactory(behaviors) {
    let index = 0
    return function() {
        const behavior = behaviors[Math.min(index, behaviors.length - 1)]
        index += 1
        return {
            readyState: 0,
            status: 0,
            responseText: "",
            open() {},
            send() {
                if (behavior === "timeout") { this.ontimeout(); return }
                if (behavior === "error") { this.onerror(); return }
                this.readyState = 4
                this.status = behavior.status
                this.responseText = behavior.body || ""
                this.onreadystatechange()
            },
            abort() {}
        }
    }
}

function manualScheduler() {
    const queue = []
    const delays = []
    return {
        delays,
        schedule(fn, ms) {
            delays.push(ms)
            queue.push(fn)
            return queue.length
        },
        cancel(id) {
            queue[id - 1] = null
        },
        flush() {
            const next = queue.shift()
            if (next) next()
        },
        get pending() { return queue.filter(Boolean).length }
    }
}

test("http.get retries server failures with capped backoff", () => {
    const scheduler = manualScheduler()
    let result = null
    Http.get("https://example.test/flaky", {
        retries: 3,
        retryDelay: 100,
        maxDelay: 150,
        schedule: scheduler.schedule,
        cancelSchedule: scheduler.cancel,
        onSuccess: (body) => { result = body },
        onError: () => assert.fail("should eventually succeed")
    }, sequenceFactory([{ status: 500 }, { status: 503 }, { status: 200, body: "ok" }]))

    scheduler.flush()
    scheduler.flush()
    assert.equal(result, "ok")
    assert.deepEqual(scheduler.delays, [100, 150])
})

test("http.get gives up after the configured attempts", () => {
    const scheduler = manualScheduler()
    let error = null
    Http.get("https://example.test/down", {
        retries: 2,
        retryDelay: 10,
        schedule: scheduler.schedule,
        cancelSchedule: scheduler.cancel,
        onSuccess: () => assert.fail("should not succeed"),
        onError: (message, status) => { error = { message, status } }
    }, sequenceFactory([{ status: 500 }]))

    scheduler.flush()
    assert.equal(error.status, 500)
    assert.equal(scheduler.pending, 0)
})

test("http.get does not retry client errors", () => {
    const scheduler = manualScheduler()
    let calls = 0
    Http.get("https://example.test/missing", {
        retries: 3,
        schedule: scheduler.schedule,
        cancelSchedule: scheduler.cancel,
        onError: () => {},
        onSuccess: () => assert.fail("should not succeed")
    }, () => {
        calls += 1
        return {
            readyState: 0,
            open() {},
            send() {
                this.readyState = 4
                this.status = 404
                this.responseText = ""
                this.onreadystatechange()
            },
            abort() {}
        }
    })
    assert.equal(calls, 1)
    assert.equal(scheduler.pending, 0)
})

test("http.get abort cancels a scheduled retry", () => {
    const scheduler = manualScheduler()
    let calls = 0
    const handle = Http.get("https://example.test/retry", {
        retries: 3,
        schedule: scheduler.schedule,
        cancelSchedule: scheduler.cancel,
        onError: () => assert.fail("aborted request must not report"),
        onSuccess: () => assert.fail("aborted request must not report")
    }, () => {
        calls += 1
        return {
            readyState: 0,
            open() {},
            send() {
                this.readyState = 4
                this.status = 500
                this.responseText = ""
                this.onreadystatechange()
            },
            abort() {}
        }
    })
    assert.equal(calls, 1)
    handle.abort()
    assert.equal(scheduler.pending, 0)
})

test("http.get sends the configured headers", () => {
    const sent = {}
    Http.get("https://example.test/headers", {
        headers: { "User-Agent": "ParaelioShell-test", "Accept": "text/html" },
        onSuccess: () => {},
        onError: () => assert.fail("should not fail")
    }, () => ({
        readyState: 0,
        open() {},
        setRequestHeader(name, value) { sent[name] = value },
        send() {
            this.readyState = 4
            this.status = 200
            this.responseText = "ok"
            this.onreadystatechange()
        },
        abort() {}
    }))
    assert.deepEqual(sent, { "User-Agent": "ParaelioShell-test", "Accept": "text/html" })
})

test("http.parseJson rejects empty and malformed documents", () => {
    assert.equal(Http.parseJson(""), null)
    assert.equal(Http.parseJson("   "), null)
    assert.equal(Http.parseJson("{broken"), null)
    assert.deepEqual(Http.parseJson('{"a":1}'), { a: 1 })
})

test("http.createCache is a bounded LRU", () => {
    const cache = Http.createCache(2)
    cache.set("a", 1)
    cache.set("b", 2)
    assert.equal(cache.get("a"), 1)
    cache.set("c", 3)
    assert.deepEqual(cache.keys(), ["a", "c"])
    assert.equal(cache.has("b"), false)
    assert.equal(cache.size, 2)

    cache.get("a")
    cache.set("d", 4)
    assert.deepEqual(cache.keys(), ["a", "d"])
})
