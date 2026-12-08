// Small HTTP helper around XMLHttpRequest.
// A factory can be injected so the logic is testable outside QML.

function get(url, handlers, xhrFactory) {
    handlers = handlers || {}
    var factory = xhrFactory || function() { return new XMLHttpRequest() }
    var xhr
    var finished = false

    function succeed(body, status) {
        if (finished) return
        finished = true
        if (handlers.onSuccess) handlers.onSuccess(body || "", status)
    }

    function fail(message, status) {
        if (finished) return
        finished = true
        if (handlers.onError) handlers.onError(message || "request failed", status || 0)
    }

    try {
        xhr = factory()
        xhr.open("GET", url, true)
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

    return {
        abort: function() {
            if (finished) return
            finished = true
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

if (typeof module !== "undefined" && module.exports) {
    module.exports = { get: get, encodeQuery: encodeQuery }
}
