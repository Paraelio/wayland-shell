// Exclusive surface coordination for the shell root.
//
// Only one keyboard-focus surface may be open at a time. The state is a plain
// immutable object so QML property bindings observe each transition.

const SURFACES = [
    "notifications",
    "controlcenter",
    "launcher",
    "clipboard",
    "btpicker",
    "wifipicker",
    "wallpaper",
    "contextmenu",
    "apihub",
    "settings",
    "powermenu"
]

function create() {
    return { active: "" }
}

function isOpen(state, name) {
    return !!state && !!name && state.active === name
}

function open(state, name) {
    if (!name)
        return closeAll(state)
    if (isOpen(state, name))
        return state
    return { active: name }
}

function close(state, name) {
    if (!isOpen(state, name))
        return state
    return { active: "" }
}

function toggle(state, name) {
    return isOpen(state, name) ? { active: "" } : open(state, name)
}

function closeAll(state) {
    return state && state.active === "" ? state : { active: "" }
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        SURFACES: SURFACES,
        create: create,
        isOpen: isOpen,
        open: open,
        close: close,
        toggle: toggle,
        closeAll: closeAll
    }
}
