pragma Singleton
import QtQuick
import "../../lib/http.js" as Http
import "../../lib/arxiv.js" as Arxiv

QtObject {
    id: root

    property string category: "math.AG"
    property var articles: []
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

        const url = "http://export.arxiv.org/api/query?search_query=cat:"
            + encodeURIComponent(category)
            + "&sortBy=submittedDate&sortOrder=descending&max_results=10"

        request = Http.get(url, {
            timeout: 10000,
            onSuccess: (body, status) => {
                root.request = null
                root.articles = Arxiv.parse(body)
                root.loading = false
            },
            onError: (message, status) => {
                root.request = null
                root.lastError = message
                console.warn("[arxiv]", message, status)
                root.articles = []
                root.loading = false
            }
        })
    }

    Component.onCompleted: fetch()
}
