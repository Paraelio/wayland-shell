// Pure helpers for the launcher's file search.

function globEscape(text) {
    return String(text || "").replace(/([\\*?\[\]])/g, "\\$1")
}

function buildFindArgs(directory, term, maxDepth) {
    return [
        "find", directory,
        "-maxdepth", String(maxDepth || 3),
        "-iname", "*" + globEscape(term) + "*",
        "-print"
    ]
}

function parseFindOutput(text, limit) {
    const out = []
    const lines = String(text || "").split("\n")
    for (let i = 0; i < lines.length; i++) {
        const line = lines[i].trim()
        if (!line)
            continue
        out.push({
            path: line,
            name: line.split("/").pop() || line,
            isFile: true
        })
        if (limit && out.length >= limit)
            break
    }
    return out
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        globEscape: globEscape,
        buildFindArgs: buildFindArgs,
        parseFindOutput: parseFindOutput
    }
}
