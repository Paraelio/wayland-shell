pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

QtObject {
    id: root

    property bool dnd: false
    property bool soundEnabled: true
    property var history: []
    readonly property int maxHistory: 100
    
    readonly property var active: server.trackedNotifications.values

    property NotificationServer server: NotificationServer {
        id: server
        keepOnReload: true
        imageSupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        actionsSupported: true

        onNotification: (notif) => {
            notif.tracked = true
            
            root.pushHistory(notif)
            const blocked = root.dnd && notif.urgency !== NotificationUrgency.Critical
            if (blocked) {
                notif.dismiss()
                return
            }

            if (root.soundEnabled && notif.urgency !== NotificationUrgency.Low) {
                root.playSound(notif)
            }
        }
    }

    function playSound(notif) {
        const sndId = notif.urgency === NotificationUrgency.Critical
                    ? "alarm-clock-elapsed"
                    : "message-new-instant"

        Quickshell.execDetached(["sh", "-c",
            "canberra-gtk-play -i " + sndId + " 2>/dev/null " +
            "|| paplay /usr/share/sounds/freedesktop/stereo/message-new-instant.oga 2>/dev/null " +
            "|| true"
        ])
    }

    function pushHistory(notif) {
        const entry = {
            "id": notif.id,
            "appName": notif.appName || "",
            "appIcon": notif.appIcon || "",
            "summary": notif.summary || "",
            "body": notif.body || "",
            "urgency": notif.urgency,
            "timestamp": Date.now()
        }
        const h = root.history.slice()
        h.unshift(entry)
        if (h.length > root.maxHistory) h.length = root.maxHistory
        root.history = h
    }

    function clearHistory() { root.history = [] }
    
    function dismissAll() {
        for (const n of root.active) {
            try { n.dismiss() } catch (e) {}
        }
    }
    
    function toggleDnd() { root.dnd = !root.dnd }
    function toggleSound() { root.soundEnabled = !root.soundEnabled }
    function dismissById(id) {
        for (const n of root.active) {
            if (n.id === id) {
                try { n.dismiss() } catch (e) {}
            }
        }    
        const h = root.history.filter(e => e.id !== id)
        root.history = h
    }
}