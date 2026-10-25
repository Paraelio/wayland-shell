.pragma library

function hiRes(url) {
    if (!url) return ""
    let u = url.toString()
    if (u.length === 0) return ""
    u = u.replace(/=w(\d+)-h(\d+)/, (_, w, h) => {
        const target = 720
        const nw = Math.max(target, parseInt(w, 10))
        const nh = Math.max(target, parseInt(h, 10))
        return `=w${nw}-h${nh}`
    })
    u = u.replace(/=s(\d+)/, (_, s) => {
        return `=s${Math.max(720, parseInt(s, 10))}`
    })
    u = u.replace(
        /\/(default|mqdefault|hqdefault|sddefault)\.jpg/,
        "/maxresdefault.jpg",
    )

    return u
}