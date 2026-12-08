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
