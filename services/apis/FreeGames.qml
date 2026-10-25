pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var games: []
    property bool loading: false

    function fetch() {
        if (proc.running) return
        loading = true
        proc.running = true
    }

    property Process proc: Process {
        running: false
        command: ["curl", "-s", "https://www.gamerpower.com/api/giveaways?platform=pc&type=game"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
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
                    console.warn("[freegames] JSON error:", e)
                }
                root.loading = false
            }
        }
    }

    Component.onCompleted: fetch()
}