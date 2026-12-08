// Session actions resolved from available tools.

function lockCommand(available) {
    available = available || {}
    if (available["hyprlock"])
        return ["hyprlock"]
    if (available["swaylock"])
        return ["swaylock"]
    return ["loginctl", "lock-session"]
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { lockCommand: lockCommand }
}
