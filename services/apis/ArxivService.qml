pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property string category: "math.AG"
    property var articles: []
    property bool loading: false

    function fetch() {
        if (proc.running) return
        loading = true
        
        const pyScript = `
import urllib.request, xml.etree.ElementTree as ET, json
url = "http://export.arxiv.org/api/query?search_query=cat:${root.category}&sortBy=submittedDate&sortOrder=descending&max_results=10"
try:
    data = urllib.request.urlopen(url).read()
    root = ET.fromstring(data)
    ns = {'a': 'http://www.w3.org/2005/Atom'}
    results = []
    for entry in root.findall('a:entry', ns):
        results.append({
            "title": entry.find('a:title', ns).text.strip().replace('\\n', ' '),
            "authors": [a.find('a:name', ns).text for a in entry.findall('a:author', ns)],
            "summary": entry.find('a:summary', ns).text.strip().replace('\\n', ' ')[:200] + "...",
            "link": entry.find('a:id', ns).text,
            "published": entry.find('a:published', ns).text[:10]
        })
    print(json.dumps(results))
except Exception as e:
    print(json.dumps([]))
`
        proc.command = ["python3", "-c", pyScript]
        proc.running = true
    }

    property Process proc: Process {
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.articles = JSON.parse(text)
                } catch (e) {
                    console.warn("[arxiv] JSON error:", e)
                    root.articles = []
                }
                root.loading = false
            }
        }
    }

    Component.onCompleted: fetch()
}