pragma Singleton
import QtQuick
import "../../services"
import "../../lib/http.js" as Http

QtObject {
    id: root

    property string username: Config.modules.gitHubContributions
    property var days: []
    property bool loading: false
    property string lastError: ""
    property var request: null

    function refresh() {
        if (loading)
            return
        if (!username || username.length === 0) {
            days = []
            loading = false
            return
        }
        loading = true
        lastError = ""
        if (request)
            request.abort()
        request = Http.get(
            "https://github-contributions-api.jogruber.de/v4/"
                + encodeURIComponent(username) + "?y=last",
            {
                timeout: 10000,
                onSuccess: (body, status) => {
                    root.request = null
                    try {
                        root.days = JSON.parse(body).contributions || []
                    } catch (e) {
                        root.lastError = "invalid response"
                        console.warn("[github] Could not parse JSON:", e)
                    }
                    root.loading = false
                },
                onError: (message, status) => {
                    root.request = null
                    root.lastError = message
                    console.warn("[github]", message, status)
                    root.loading = false
                }
            })
    }

    onUsernameChanged: refresh()

    Component.onCompleted: refresh()

    property Timer timer: Timer {
        interval: 86400000
        running: root.username.length > 0
        repeat: true
        onTriggered: root.refresh()
    }
}
