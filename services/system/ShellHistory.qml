pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property var history: []
    property bool loaded: false

    function load() {
        if (loaded || proc.running) return
        proc.running = true
    }

    function search(query) {
        if (!loaded) return []
        
        const q = (query || "").toLowerCase().trim()
        if (q.length === 0) return history.slice(0, 50)

        const results = []
        const seen = new Set()
        
        for (let i = 0; i < history.length; i++) {
            const cmd = history[i]
            if (cmd.toLowerCase().includes(q) && !seen.has(cmd)) {
                results.push(cmd)
                seen.add(cmd)
                if (results.length >= 50) break
            }
        }
        return results
    }

    property Process proc: Process {
        running: false
        command: ["sh", "-c", 
            "if [ -f ~/.zsh_history ]; then " +
            "  sed 's/^: [0-9]*:[0-9]*;//' ~/.zsh_history | grep -v '^ ' | tac | head -n 5000; " +
            "elif [ -f ~/.bash_history ]; then " +
            "  tac ~/.bash_history | head -n 5000; " +
            "fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(l => l.trim().length > 0)
                root.history = lines
                root.loaded = true
            }
        }
    }
}