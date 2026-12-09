# Notifications

Notification handling is split between the `Notifs` service, a shared card and
two surfaces. The service owns the whole lifecycle; the surfaces only render
records and forward user intent.

## Service

`src/services/media/Notifs.qml` is a singleton that owns a Quickshell
`NotificationServer` and keeps one ordered record list:

- A record is **live** while it may still appear as a toast. After the timeout
  it becomes an archived history entry (unless the sender marked it
  `transient`).
- History is bounded by `notifications.historyLimit`; live toasts are always
  kept, so a limit of `0` still allows popups.
- A repeated notification id replaces the previous record and moves it back to
  the newest position.
- `expireTimeout` from the sender (seconds), notification urgency, `resident`
  and `transient` are honored. Critical notifications without an explicit
  timeout do not expire automatically; low urgency uses a shorter default.
- Do Not Disturb applies to internal and external notifications alike.
  Non-critical notifications are archived silently, critical ones still toast.
- Native `NotificationAction` objects are kept only while the notification is
  live. Invoking an action on a non-resident notification dismisses it; the
  `default` action is invoked by clicking a card.
- The server advertises only the capabilities the UI implements: body text,
  actions and images. Markup, body images, hyperlinks, inline replies, action
  icons and persistence stay off.

The deterministic parts (timeout resolution, pause/resume, deduplication,
history trimming, grouping, timestamps, action lookup) live in
`src/lib/notifications.js` and are covered by `tests/unit/notifications.test.mjs`.

Public service state/API preserved from the previous revision: `dnd`,
`soundEnabled`, `history`, `localToasts`, `active`, `server`, `notify()`,
`playSound()`, `pushHistory()`, `clearHistory()`, `dismissAll()`,
`toggleDnd()`, `toggleSound()`, `dismissById()` and `dismissLocal()`.

Additional service API used by the surfaces: `groups`, `maxHistory`,
`maxToasts`, `defaultExpireTimeout`, `animationDuration`, `dismissGroup()`,
`pauseExpiry()`, `resumeExpiry()`, `invokeAction()`, `activate()`.

## Surfaces

| File | Responsibility |
|------|----------------|
| `NotificationToasts.qml` | Top-right toast stack; animates entry/exit and hides when empty |
| `NotificationCard.qml` | Shared card: plain, avatar, content image and action layouts |
| `NotificationCenter.qml` | Grouped history with DND, per-group and global dismissal |

`NotificationCard` chooses an avatar layout for roughly square images and a
content banner otherwise. The decision is geometric; there are no
application-specific rules. Timestamps only appear in the center.

Image sources come from the sender's image hints. Quickshell maps every
`image-path` that is not a `file:` URI to a themed icon lookup, which turns
URLs into the missing-image placeholder. `Notifs` therefore prefers the
original `image-path`/`image_path` hint when it is a `file:`, `http(s):`,
`qrc:` or `data:` URI and only falls back to the server value for icon names
and embedded `image-data` handles.

`NotificationToasts` exists only while there are active toasts (plus the exit
animation), so it does not block pointer input when empty. Hovering a card
pauses its expiration; leaving resumes the remaining time.

## Center behavior

- Notifications are grouped by `appName`, newest group first.
- Each group expands or collapses. The header shows the application icon, item
  count, latest timestamp and a dismiss button for the whole group.
- Cards expose images, timestamps and sender actions when available.
- The close button on a card dismisses only that notification. `Clear all` in
  the header dismisses every live notification and clears the history.

## Keys and IPC

- Notification center: `Esc` closes.
- Clicking a card invokes its default action, or dismisses it when the sender
  did not provide one.
- `notifications` exposes `toggle`, `open`, `close`, `clear` and `dnd`. `clear`
  removes archived history and keeps live toasts; the center's `Clear all`
  button dismisses everything.

## Configuration

See [`docs/config/README.md`](../config/README.md#notifications) for
`notifications.expireTimeout`, `maxToasts`, `historyLimit` and
`animationDuration`.
