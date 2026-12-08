pragma Singleton
import QtQuick
import "../../lib/http.js" as Http

QtObject {
    id: root

    readonly property string endpoint:
        "https://www.gamerpower.com/api/giveaways?platform=pc&type=game"

    property var games: []
    property bool loading: false
    property string lastError: ""
    property var request: null

    function fetch() {
        if (loading)
            return
        loading = true
        lastError = ""
        if (request)
            request.abort()
        request = Http.get(endpoint, {
            timeout: 10000,
            onSuccess: (body, status) => {
                root.request = null
                try {
                    const data = JSON.parse(body)
                    const out = []
                    for (let i = 0; i < data.length && i < 10; i++) {
                        out.push({
                            id: data[i].id,
                            title: data[i].title,
                            thumbnail: data[i].thumbnail,
                            worth: data[i].worth,
                            url: data[i].open_giveaway_url,
                            platform: data[i].platforms,
                            endDate: data[i].end_date
                        })
                    }
                    root.games = out
                } catch (e) {
                    root.lastError = "invalid response"
                    console.warn("[freegames] JSON error:", e)
                }
                root.loading = false
            },
            onError: (message, status) => {
                root.request = null
                root.lastError = message
                console.warn("[freegames]", message, status)
                root.loading = false
            }
        })
    }

    Component.onCompleted: fetch()
}
