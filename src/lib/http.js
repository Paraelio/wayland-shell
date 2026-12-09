// Small HTTP helper around XMLHttpRequest.
// A factory can be injected so the logic is testable outside QML.

// Honest identification for servers that reject the default Qt user agent.
var USER_AGENT = "ParaelioShell/0.1 (+https://github.com/Paraelio/wayland-shell)"

function get(url, handlers, xhrFactory) {
    handlers = handlers || {}
    var factory = xhrFactory || function() { return new XMLHttpRequest() }
    var headers = handlers.headers || {}
    var xhr = null
    var timer = null
    var finished = false
    var attempt = 0
    var maxAttempts = Math.max(1, handlers.retries || 1)
    var baseDelay = handlers.retryDelay || 500
    var maxDelay = handlers.maxDelay || 8000
    var schedule = handlers.schedule || function(fn, ms) { return setTimeout(fn, ms) }
    var cancelSchedule = handlers.cancelSchedule || function(id) { clearTimeout(id) }

    function succeed(body, status) {
        if (finished) return
        finished = true
        if (handlers.onSuccess) handlers.onSuccess(body || "", status)
    }

    function retryable(status) {
        // No response (network error/timeout) or a server-side failure.
        return status === 0 || status >= 500
    }

    function fail(message, status) {
        if (finished) return
        if (retryable(status) && attempt + 1 < maxAttempts) {
            var delay = Math.min(baseDelay * Math.pow(2, attempt), maxDelay)
            attempt += 1
            timer = schedule(run, delay)
            return
        }
        finished = true
        if (handlers.onError) handlers.onError(message || "request failed", status || 0)
    }

    function run() {
        timer = null
        if (finished) return
        try {
            xhr = factory()
            xhr.open("GET", url, true)
            for (var name in headers) {
                if (!Object.prototype.hasOwnProperty.call(headers, name)) continue
                if (xhr.setRequestHeader) xhr.setRequestHeader(name, headers[name])
            }
            xhr.timeout = handlers.timeout || 10000
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== 4) return
                if (xhr.status >= 200 && xhr.status < 300) succeed(xhr.responseText, xhr.status)
                else fail("HTTP " + xhr.status, xhr.status)
            }
            xhr.ontimeout = function() { fail("timeout") }
            xhr.onerror = function() { fail("network error") }
            xhr.send()
        } catch (e) {
            fail(String(e))
        }
    }

    run()

    return {
        abort: function() {
            if (finished) return
            finished = true
            if (timer !== null) {
                cancelSchedule(timer)
                timer = null
            }
            try { if (xhr) xhr.abort() } catch (e) {}
        }
    }
}

function encodeQuery(params) {
    var parts = []
    for (var key in params) {
        if (!Object.prototype.hasOwnProperty.call(params, key)) continue
        parts.push(encodeURIComponent(key) + "=" + encodeURIComponent(params[key]))
    }
    return parts.join("&")
}

// Parse a JSON body without throwing. Returns null for empty or malformed
// documents so callers can keep their last good state.
function parseJson(text) {
    if (typeof text !== "string" || text.trim().length === 0)
        return null
    try {
        return JSON.parse(text)
    } catch (e) {
        return null
    }
}

// Bounded least-recently-used cache. Reading a key refreshes it; the oldest
// key is evicted when the limit is exceeded.
function createCache(limit) {
    var capacity = limit > 0 ? limit : 16
    var entries = new Map()
    return {
        get: function(key) {
            if (!entries.has(key))
                return undefined
            var value = entries.get(key)
            entries.delete(key)
            entries.set(key, value)
            return value
        },
        set: function(key, value) {
            if (entries.has(key))
                entries.delete(key)
            entries.set(key, value)
            while (entries.size > capacity) {
                var oldest = entries.keys().next().value
                entries.delete(oldest)
            }
        },
        has: function(key) {
            return entries.has(key)
        },
        keys: function() {
            return Array.from(entries.keys())
        },
        get size() {
            return entries.size
        }
    }
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        get: get,
        encodeQuery: encodeQuery,
        parseJson: parseJson,
        createCache: createCache,
        USER_AGENT: USER_AGENT
    }
}
