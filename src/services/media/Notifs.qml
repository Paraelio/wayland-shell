pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../../services"
QtObject {
    id: root

    property bool dnd: false
    property bool soundEnabled: true
    property var history: []
    property var localToasts: []
    property int _localSeq: 0
    readonly property int maxHistory: 100

    readonly property var active:
        serverObj.trackedNotifications.values.concat(root.localToasts)

    property NotificationServer server: NotificationServer {
        id: serverObj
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

        if (Capabilities.canberra) {
            Quickshell.execDetached(["canberra-gtk-play", "-i", sndId])
            return
        }
        if (Capabilities.paplay) {
            Quickshell.execDetached(["paplay",
                "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"])
        }
    }

    // Internal feedback channel for the shell's own actions.
    function notify(summary, body, icon) {
        const id = -1 * (++root._localSeq)
        const toast = {
            "id": id,
            "appName": "QuickMuse",
            "appIcon": icon || "",
            "summary": summary || "",
            "body": body || "",
            "urgency": NotificationUrgency.Normal,
            "image": "",
            "expiresAt": Date.now() + 4000,
            "dismiss": function() { root.dismissLocal(id) },
            "expire": function() { root.dismissLocal(id) }
        }
        root.pushHistory(toast)
        root.localToasts = [toast].concat(root.localToasts)
    }

    function dismissLocal(id) {
        root.localToasts = root.localToasts.filter(t => t.id !== id)
    }

    property Timer localTimer: Timer {
        interval: 500
        repeat: true
        running: root.localToasts.length > 0
        onTriggered: {
            const now = Date.now()
            root.localToasts = root.localToasts.filter(t => t.expiresAt > now)
        }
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