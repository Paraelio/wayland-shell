// Pure helpers for the wallpaper carousel.
//
// Slots hold absolute item indices. Keeping them absolute (instead of modulo)
// lets a slot move continuously while the window rolls: one slot is recycled to
// the opposite side and every other slot keeps its identity.

function initialWindow(base, slotCount, centerSlot) {
    const out = []
    for (let i = 0; i < slotCount; i++)
        out.push(base + i - centerSlot)
    return out
}

// Keep the same slots, but ensure their items are exactly the consecutive
// window [target - centerSlot, target + centerSlot]. Slots already inside the
// window keep their item; the slot that left is assigned the item that entered.
function normalizeWindow(items, target, centerSlot, total) {
    if (!total || total <= 0)
        return []

    const out = items.slice()
    const desired = []
    for (let i = 0; i < items.length; i++)
        desired.push(target - centerSlot + i)

    // First keep every slot that is already inside the new window. Assigning
    // missing items in the same pass would shift all later slots by one.
    const used = new Array(desired.length).fill(false)
    const inside = new Array(out.length).fill(false)
    for (let i = 0; i < out.length; i++) {
        const found = desired.indexOf(out[i])
        if (found >= 0 && !used[found]) {
            used[found] = true
            inside[i] = true
        }
    }

    // Then recycle only the slots that left the window.
    for (let i = 0; i < out.length; i++) {
        if (inside[i])
            continue
        const missing = used.indexOf(false)
        if (missing < 0)
            continue
        out[i] = desired[missing]
        used[missing] = true
    }
    return out
}

function relative(item, position) {
    return item - position
}

if (typeof module !== "undefined" && module.exports) {
    module.exports = {
        initialWindow: initialWindow,
        normalizeWindow: normalizeWindow,
        relative: relative
    }
}
