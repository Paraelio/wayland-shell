pragma Singleton
import QtQuick
import "../../lib/http.js" as Http
import "../../lib/euler.js" as Euler

QtObject {
    id: root

    property var problem: null
    property bool loading: false
    property string lastError: ""
    property var request: null

    function fetchRandom() {
        if (loading)
            return
        loading = true
        lastError = ""
        if (request)
            request.abort()

        const num = Math.floor(Math.random() * 900) + 1
        request = Http.get("https://projecteuler.net/problem=" + num, {
            timeout: 15000,
            headers: { "User-Agent": Http.USER_AGENT },
            onSuccess: (body, status) => {
                root.request = null
                root.problem = Euler.parse(body, num)
                root.loading = false
            },
            onError: (message, status) => {
                root.request = null
                root.lastError = message
                console.warn("[euler]", message, status)
                root.problem = null
                root.loading = false
            }
        })
    }
}
