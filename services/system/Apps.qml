pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root

    readonly property var all: {
        try {
            return DesktopEntries.applications.values
                .filter(e => e && e.name && !e.noDisplay)
        } catch (e) {
            console.warn("[apps] DesktopEntries unavailable:", e)
            return []
        }
    }

    function search(query) {
        const q = (query || "").trim().toLowerCase()
        if (q.length === 0) {
            return root.all.slice().sort((a, b) =>
                (a.name || "").localeCompare(b.name || "")
            )
        }

        const results = []
        for (let i = 0; i < root.all.length; i++) {
            const app = root.all[i]
            const name = (app.name || "").toLowerCase()
            const generic = (app.genericName || "").toLowerCase()
            const comment = (app.comment || "").toLowerCase()
            const id = (app.id || "").toLowerCase()

            let score = 0
            if (name === q) score = 1000
            else if (name.startsWith(q)) score = 900 - name.length
            else if (name.includes(q)) score = 700 - name.indexOf(q)
            else if (generic.startsWith(q)) score = 600
            else if (generic.includes(q)) score = 500
            else if (id.includes(q)) score = 400
            else if (comment.includes(q)) score = 300
            else {
                const sub = subsequenceScore(name, q)
                if (sub > 0) score = 100 + sub
            }

            if (score > 0) results.push({ app: app, score: score })
        }
        results.sort((a, b) => b.score - a.score)
        return results.map(r => r.app)
    }

    function subsequenceScore(text, query) {
        let qi = 0
        let score = 0
        let lastMatch = -1
        for (let i = 0; i < text.length && qi < query.length; i++) {
            if (text[i] === query[qi]) {
                score += (lastMatch === i - 1) ? 10 : 3
                lastMatch = i
                qi++
            }
        }
        return qi === query.length ? score : 0
    }
}