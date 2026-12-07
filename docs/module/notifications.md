# Notifications

Notification handling is split between the `Notifs` service and two surfaces.

## Service

`src/services/media/Notifs.qml` is a singleton that owns a Quickshell `NotificationServer`:

- Tracks active notifications.
- Keeps a history (up to 100 entries).
- Supports Do Not Disturb and sound toggles.
- Plays a sound through `canberra-gtk-play` or `paplay` when enabled.
- Provides `clearHistory()`, `dismissAll()`, `toggleDnd()`, `toggleSound()`, and `dismissById()`.

## Surfaces

| File | Responsibility |
|------|----------------|
| `NotificationToasts.qml` | Top-right toast stack for active notifications |
| `NotificationToast.qml` | Single toast card |
| `NotificationCenter.qml` | History panel with DND and clear controls |

`NotificationToasts` only exists while there are active notifications, so it does not block pointer input when empty.

## Keys

- Notification center: `Esc` closes.
- Clicking a history entry dismisses it by id.

## IPC

`notifications` exposes `toggle`, `open`, `close`, `clear`, and `dnd`.
