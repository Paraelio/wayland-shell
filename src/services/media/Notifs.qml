pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../../services"
import "../../lib/notifications.js" as NotificationLib

QtObject {
    id: root

    property bool dnd: false
    property bool soundEnabled: true

    // Effective notification settings. The defaults and validation live in
    // src/lib/config.js; the service only consumes the validated values.
    readonly property int maxHistory: Config.notifications.historyLimit
    readonly property int maxToasts: Config.notifications.maxToasts
    readonly property int defaultExpireTimeout: Config.notifications.expireTimeout
    readonly property int animationDuration: Config.notifications.animationDuration

    // All retained notifications, newest first. A record is live while its
    // toast may still be visible; after expiry it remains here as history.
    property var _records: []
    property int _localSeq: 0

    // Public API kept compatible with the previous service.
    property var history: root._records.filter(record => !record.transient)
    property var active: NotificationLib.visibleToasts(root._records, root.maxToasts)
    property var localToasts: root.active.filter(record => record.internal === true)
    readonly property var groups: NotificationLib.groupByApp(root.history)

    readonly property bool _hasTimedEntries: root._records.some(record => record.live === true && record.expiresAt > 0)

    property NotificationServer server: NotificationServer {
        id: serverObj
        keepOnReload: true

        // Advertise only what the UI really renders. Markup, body images,
        // hyperlinks, inline replies and action icons are intentionally off.
        bodySupported: true
        bodyMarkupSupported: false
        bodyImagesSupported: false
        bodyHyperlinksSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false
        persistenceSupported: false

        onNotification: notif => root._ingestNotification(notif)
    }

    property Timer expirationTimer: Timer {
        interval: 200
        repeat: true
        running: root._hasTimedEntries
        onTriggered: root._expireDue()
    }

    onMaxHistoryChanged: root._records = NotificationLib.trimHistory(root._records, root.maxHistory)

    function _commit(records) {
        root._records = NotificationLib.trimHistory(records, root.maxHistory);
    }

    function _actionsOf(notification) {
        const actions = [];
        const list = notification && notification.actions ? notification.actions : [];
        for (let i = 0; i < list.length; i++)
            actions.push(list[i]);
        return actions;
    }

    function _ingestNotification(notif) {
        if (!notif)
            return;
        notif.tracked = true;

        // A re-used id replaces the previous notification. Close the old live
        // object when it is a different object so the server does not keep an
        // orphan tracked notification.
        const previous = NotificationLib.findById(root._records, notif.id);
        if (previous && previous.notification && previous.notification !== notif) {
            try {
                previous.notification.dismiss();
            } catch (error) {}
        }

        const now = Date.now();
        const urgency = notif.urgency;
        const blocked = root.dnd && urgency !== NotificationUrgency.Critical;
        const timeoutMs = NotificationLib.resolveExpireTimeout(notif.expireTimeout, urgency, root.defaultExpireTimeout);

        const record = {
            "id": notif.id,
            "internal": false,
            "appName": notif.appName || "",
            "appIcon": notif.appIcon || "",
            "summary": notif.summary || "",
            "body": notif.body || "",
            "urgency": urgency,
            "image": NotificationLib.imageSource(notif.hints, notif.image),
            "desktopEntry": notif.desktopEntry || "",
            "actions": blocked ? [] : root._actionsOf(notif),
            "notification": blocked ? null : notif,
            "timestamp": now,
            "expireTimeout": notif.expireTimeout,
            "timeoutMs": timeoutMs,
            "expiresAt": (!blocked && !notif.resident) ? NotificationLib.expiresAt(now, timeoutMs) : 0,
            "paused": false,
            "remainingMs": 0,
            "resident": notif.resident === true,
            "transient": notif.transient === true,
            "live": !blocked,
            "showToast": !blocked
        };

        try {
            notif.closed.connect(function (reason) {
                root._onClosed(notif);
            });
        } catch (error) {
            console.warn("[Notifs] failed to observe notification close", error);
        }

        if (record.transient && blocked) {
            try {
                notif.dismiss();
            } catch (error) {}
            return;
        }

        root._commit(NotificationLib.upsert(root._records, record));

        if (blocked) {
            try {
                notif.dismiss();
            } catch (error) {}
            return;
        }

        if (root.soundEnabled && urgency !== NotificationUrgency.Low)
            root.playSound(notif);
    }

    function _onClosed(notif) {
        const record = NotificationLib.findById(root._records, notif.id);
        // A replacement with the same id must not be archived by the close
        // signal of the notification it replaced.
        if (!record || record.live !== true || record.notification !== notif)
            return;
        if (record.transient)
            root._commit(NotificationLib.removeById(root._records, record.id));
        else
            root._commit(NotificationLib.replaceById(root._records, NotificationLib.archive(record)));
    }

    function _expireDue() {
        const now = Date.now();
        const due = [];
        for (let i = 0; i < root._records.length; i++) {
            if (NotificationLib.isExpired(root._records[i], now))
                due.push(root._records[i].id);
        }
        for (let i = 0; i < due.length; i++)
            root._expireById(due[i]);
    }

    function _expireById(id) {
        const record = NotificationLib.findById(root._records, id);
        if (!record || record.live !== true)
            return;
        const notification = record.notification;
        if (record.transient)
            root._commit(NotificationLib.removeById(root._records, id));
        else
            root._commit(NotificationLib.replaceById(root._records, NotificationLib.archive(record)));

        if (notification) {
            try {
                notification.expire();
            } catch (error) {}
        }
    }

    // Internal notifications now follow the same lifecycle as external ones:
    // DND, history, transient/resident semantics and expiration are handled by
    // this service, not by the toast component.
    function notify(summary, body, icon, options) {
        const opts = options || {};
        const now = Date.now();
        const urgency = opts.urgency !== undefined ? opts.urgency : NotificationUrgency.Normal;
        const resident = opts.resident === true;
        const isTransient = opts.transient === true;
        const blocked = root.dnd && urgency !== NotificationUrgency.Critical;
        const timeoutMs = NotificationLib.resolveExpireTimeout(opts.expireTimeout !== undefined ? opts.expireTimeout : -1, urgency, root.defaultExpireTimeout);
        const id = -1 * (++root._localSeq);

        const record = {
            "id": id,
            "internal": true,
            "appName": "Paraelio Shell",
            "appIcon": icon || "",
            "summary": summary || "",
            "body": body || "",
            "urgency": urgency,
            "image": "",
            "desktopEntry": "",
            "actions": [],
            "notification": null,
            "timestamp": now,
            "expireTimeout": opts.expireTimeout !== undefined ? opts.expireTimeout : -1,
            "timeoutMs": timeoutMs,
            "expiresAt": (!blocked && !resident) ? NotificationLib.expiresAt(now, timeoutMs) : 0,
            "paused": false,
            "remainingMs": 0,
            "resident": resident,
            "transient": isTransient,
            "live": !blocked,
            "showToast": !blocked
        };

        if (isTransient && blocked)
            return id;

        root._commit(NotificationLib.upsert(root._records, record));

        if (!blocked && opts.sound === true && root.soundEnabled && urgency !== NotificationUrgency.Low)
            root.playSound(record);

        return id;
    }

    function playSound(notif) {
        if (!notif)
            return;
        const sndId = notif.urgency === NotificationUrgency.Critical ? "alarm-clock-elapsed" : "message-new-instant";

        if (Capabilities.canberra) {
            Quickshell.execDetached(["canberra-gtk-play", "-i", sndId]);
            return;
        }
        if (Capabilities.paplay) {
            Quickshell.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"]);
        }
    }

    function pushHistory(notif) {
        if (!notif || notif.id === undefined)
            return;
        if (NotificationLib.findById(root._records, notif.id))
            return;
        const record = {
            "id": notif.id,
            "internal": notif.internal === true,
            "appName": notif.appName || "",
            "appIcon": notif.appIcon || "",
            "summary": notif.summary || "",
            "body": notif.body || "",
            "urgency": notif.urgency !== undefined ? notif.urgency : NotificationUrgency.Normal,
            "image": notif.image || "",
            "desktopEntry": notif.desktopEntry || "",
            "actions": [],
            "notification": null,
            "timestamp": notif.timestamp || Date.now(),
            "expireTimeout": -1,
            "timeoutMs": 0,
            "expiresAt": 0,
            "paused": false,
            "remainingMs": 0,
            "resident": false,
            "transient": notif.transient === true,
            "live": false,
            "showToast": false
        };
        root._commit(NotificationLib.upsert(root._records, record));
    }

    function clearHistory() {
        root._commit(root._records.filter(record => record.live === true));
    }

    function dismissAll() {
        const notifications = [];
        for (let i = 0; i < root._records.length; i++) {
            if (root._records[i].notification)
                notifications.push(root._records[i].notification);
        }
        root._records = [];
        for (let i = 0; i < notifications.length; i++) {
            try {
                notifications[i].dismiss();
            } catch (error) {}
        }
    }

    function toggleDnd() {
        root.dnd = !root.dnd;
    }

    function toggleSound() {
        root.soundEnabled = !root.soundEnabled;
    }

    function dismissById(id) {
        const record = NotificationLib.findById(root._records, id);
        if (!record)
            return;
        const notification = record.notification;
        root._commit(NotificationLib.removeById(root._records, id));
        if (notification) {
            try {
                notification.dismiss();
            } catch (error) {}
        }
    }

    function dismissLocal(id) {
        root.dismissById(id);
    }

    function dismissGroup(key) {
        const notifications = [];
        const remaining = [];
        for (let i = 0; i < root._records.length; i++) {
            const record = root._records[i];
            if (NotificationLib.groupKey(record) === key) {
                if (record.notification)
                    notifications.push(record.notification);
            } else {
                remaining.push(record);
            }
        }
        root._records = remaining;
        for (let i = 0; i < notifications.length; i++) {
            try {
                notifications[i].dismiss();
            } catch (error) {}
        }
    }

    // Hover changes only the timer deadline. Mutating the record in place
    // avoids rebuilding the list models (and the hovered card) every time the
    // pointer enters or leaves a toast.
    function pauseExpiry(id) {
        const record = NotificationLib.findById(root._records, id);
        if (!record)
            return;
        const paused = NotificationLib.pause(record, Date.now());
        if (paused !== record)
            Object.assign(record, paused);
    }

    function resumeExpiry(id) {
        const record = NotificationLib.findById(root._records, id);
        if (!record)
            return;
        const resumed = NotificationLib.resume(record, Date.now());
        if (resumed !== record)
            Object.assign(record, resumed);
    }

    function invokeAction(id, identifier) {
        const record = NotificationLib.findById(root._records, id);
        if (!record || record.live !== true)
            return false;

        const action = NotificationLib.findAction(record.actions, identifier);
        if (!action)
            return false;

        const resident = record.notification ? record.notification.resident === true : record.resident === true;

        try {
            action.invoke();
        } catch (error) {
            console.warn("[Notifs] failed to invoke action", identifier, error);
            return false;
        }

        if (!resident)
            root.dismissById(id);
        return true;
    }

    // The default action is invoked by clicking the card. When the sender did
    // not provide one, clicking behaves like the previous toast: dismiss.
    function activate(id) {
        const record = NotificationLib.findById(root._records, id);
        if (!record || record.live !== true)
            return false;

        const action = NotificationLib.defaultAction(record.actions);
        if (action)
            return root.invokeAction(id, action.identifier);

        root.dismissById(id);
        return true;
    }
}
