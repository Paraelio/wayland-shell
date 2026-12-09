// Resolve a terminal without hardcoding a personal application.

function candidates(available, env) {
    const out = []
    available = available || {}
    env = env || {}

    if (available["xdg-terminal-exec"])
        out.push({ command: ["xdg-terminal-exec"], separator: [] })

    if (env.TERMINAL)
        out.push({ command: [env.TERMINAL], separator: ["-e"] })

    const terminals = [
        { name: "foot", separator: ["-e"] },
        { name: "kitty", separator: ["-e"] },
        { name: "alacritty", separator: ["-e"] },
        { name: "wezterm", separator: ["start", "--"] }
    ]
    for (let i = 0; i < terminals.length; i++) {
        if (available[terminals[i].name])
            out.push({ command: [terminals[i].name], separator: terminals[i].separator })
    }
    return out
}

function shell(env) {
    return (env && env.SHELL) || "sh"
}

function build(entry, shellPath, command) {
    // The user command is intentionally shell text. The shell path is data,
    // so pass it as a positional argument instead of concatenating it.
    return entry.command.concat(
        entry.separator,
        ["sh", "-c", command + "; exec \"$1\"", "paraelio-shell-terminal", shellPath]
    )
}

function resolve(available, env, command) {
    const list = candidates(available, env)
    if (list.length === 0)
        return []
    return build(list[0], shell(env), command)
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = { candidates: candidates, resolve: resolve, build: build }
}
