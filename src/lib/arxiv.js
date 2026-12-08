// arXiv Atom feed parser. Pure JavaScript so it can be unit tested.

function decodeEntities(text) {
    return (text || "")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&quot;/g, "\"")
        .replace(/&#39;/g, "'")
        .replace(/&amp;/g, "&")
}

function stripTags(text) {
    return decodeEntities((text || "").replace(/<[^>]*>/g, " "))
        .replace(/\s+/g, " ")
        .trim()
}

function firstTag(xml, tag) {
    var match = xml.match(new RegExp("<" + tag + "\\b[^>]*>([\\s\\S]*?)</" + tag + ">", "i"))
    return match ? stripTags(match[1]) : ""
}

function parse(xml) {
    var out = []
    var entryPattern = /<entry\b[^>]*>([\s\S]*?)<\/entry>/gi
    var match
    while ((match = entryPattern.exec(xml || "")) !== null) {
        var entry = match[1]
        var authors = []
        var authorPattern = /<author\b[^>]*>([\s\S]*?)<\/author>/gi
        var authorMatch
        while ((authorMatch = authorPattern.exec(entry)) !== null) {
            var name = firstTag(authorMatch[1], "name")
            if (name) authors.push(name)
        }
        var summary = firstTag(entry, "summary")
        if (summary.length > 200) summary = summary.substring(0, 200) + "..."
        out.push({
            title: firstTag(entry, "title"),
            authors: authors,
            summary: summary,
            link: firstTag(entry, "id"),
            published: firstTag(entry, "published").substring(0, 10)
        })
    }
    return out
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { parse: parse, stripTags: stripTags, decodeEntities: decodeEntities }
}
