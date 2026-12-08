// Project Euler problem page parser. Pure JavaScript, no images or Python.

function decodeEntities(text) {
    return (text || "")
        .replace(/&nbsp;/g, " ")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&quot;/g, "\"")
        .replace(/&#39;/g, "'")
        .replace(/&amp;/g, "&")
}

function toText(html) {
    return decodeEntities(
        (html || "")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<\/p>/gi, "\n\n")
            .replace(/<[^>]*>/g, " ")
    )
        .replace(/[ \t]+/g, " ")
        .replace(/\n{3,}/g, "\n\n")
        .trim()
}

// Extract a div by tag depth so nested markup does not truncate the content.
function extractDiv(html, marker) {
    var start = html.indexOf(marker)
    if (start < 0) return ""
    var open = html.indexOf(">", start)
    if (open < 0) return ""
    var depth = 1
    var i = open + 1
    while (i < html.length && depth > 0) {
        var nextOpen = html.indexOf("<div", i)
        var nextClose = html.indexOf("</div", i)
        if (nextClose < 0) break
        if (nextOpen >= 0 && nextOpen < nextClose) {
            depth++
            i = nextOpen + 4
        } else {
            depth--
            i = nextClose + 5
        }
    }
    return html.substring(open + 1, i - 5)
}

function parse(html, number) {
    var titleMatch = (html || "").match(/<h2[^>]*>([\s\S]*?)<\/h2>/i)
    var title = titleMatch ? toText(titleMatch[1]) : "Untitled"
    var content = extractDiv(html || "", '<div class="problem_content"')
    var description = content.length > 0 ? toText(content) : ""
    return {
        number: number,
        title: title,
        description: description,
        link: "https://projecteuler.net/problem=" + number
    }
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { parse: parse, toText: toText, extractDiv: extractDiv }
}
