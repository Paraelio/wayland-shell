// Pure duration resolution for theme transitions.
// The configured duration is the maximum. When the wallpaper crossfade planned
// a shorter remaining time, use it, but never extend an already expired plan.

function resolveDuration(configured, plannedRemaining, plannedAt, now) {
    if (typeof configured !== "number" || !isFinite(configured) || configured <= 0)
        return 0
    if (typeof plannedRemaining === "number" && plannedRemaining > 0
            && typeof plannedAt === "number" && plannedAt > 0
            && typeof now === "number") {
        const remaining = plannedRemaining - (now - plannedAt)
        if (remaining > 0)
            return Math.min(configured, Math.round(remaining))
    }
    return configured
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { resolveDuration: resolveDuration }
