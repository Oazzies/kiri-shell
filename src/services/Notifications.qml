pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "NotificationModel.js" as NotificationModel
import qs.theme

// Notifications: Greige's notification server (org.freedesktop.Notifications; no other
// notification daemon may run beside it). It keeps the history the calendar popup lists, the
// toasts on screen, and Do Not Disturb: the user's switch, and an automatic one while a
// fullscreen window shows, which holds new notifications and shows them when it ends. If
// another server already owns the name, Quickshell logs one warning and takes over when that
// one leaves. What a notification says is never logged (CLAUDE.local.md); only counts and app
// names, at debug level. The rules live in NotificationModel.js.
Singleton {
    id: root

    /// The history, newest first: a list of { id, notification, time }, where notification
    /// is Quickshell's Notification and time the Date it arrived.
    readonly property var history: root.entries
    /// The notifications showing as toasts, oldest first, entries as in `history`.
    readonly property var toasts: root.toastEntries
    /// The user's Do Not Disturb: only critical notifications show as toasts.
    property bool doNotDisturb: false
    /// True while a fullscreen window shows on any screen, such as a game: new notifications
    /// are held, then shown when it ends.
    readonly property bool autoQuiet: Quickshell.screens.some(s => Windows.hasFullscreen(s))

    // Kept separately so the public lists above stay read-only to the UI.
    property var entries: []
    property var toastEntries: []
    // Notifications that arrived during the automatic quiet time, oldest first.
    property var held: []

    // A notification is destroyed once closed, and bindings on a card can run once more
    // before the card goes, so the functions below read it through `?.`.

    /// Returns how long the toast of `entry` stays, in milliseconds, or 0 for "until
    /// dismissed".
    function toastDuration(entry: var): int {
        const n = entry.notification;
        if (!n)
            return 0;
        return NotificationModel.toastDuration(n.expireTimeout, n.urgency === NotificationUrgency.Critical, Tokens.notificationToastDuration);
    }

    /// Returns how to draw `entry`'s icon: { image } with a URL for the sender's picture or
    /// theme icon, or { icon } with the name of one of Greige's icons. A pinned app gets its
    /// Greige icon, as in the dock.
    function iconFor(entry: var): var {
        const n = entry.notification;
        if (!n)
            return {
                "icon": "app"
            };
        if (n.image !== "")
            return {
                "image": n.image
            };
        const slot = NotificationModel.slotIcon(Apps.pinned, n.desktopEntry, n.appName);
        if (slot !== "")
            return {
                "icon": slot
            };
        const name = n.appIcon;
        if (name.startsWith("/"))
            return {
                "image": "file://" + name
            };
        if (name.includes("://"))
            return {
                "image": name
            };
        if (name !== "" && Quickshell.hasThemeIcon(name))
            return {
                "image": Quickshell.iconPath(name)
            };
        return {
            "icon": "app"
        };
    }

    /// Returns `entry`'s progress from 0 to 1, from the notification's "value" hint (a
    /// download, for example), or -1 without one.
    function progressOf(entry: var): real {
        const value = entry.notification?.hints?.value;
        return typeof value === "number" ? Math.max(0, Math.min(100, value)) / 100 : -1;
    }

    /// Returns how long ago `entry` arrived, as its card shows it ("2 min"). Updates with
    /// the minute when used in a binding.
    function ago(entry: var): string {
        return NotificationModel.relativeTime(entry.time, Time.now, Time.dateLocale);
    }

    /// Returns the action a click on `entry`'s card runs (the "default" action), or null.
    function defaultAction(entry: var): NotificationAction {
        return entry.notification?.actions.find(a => a.identifier === "default") ?? null;
    }

    /// Returns `entry`'s actions that get a button: every action but the default one.
    function buttonActions(entry: var): list<NotificationAction> {
        return entry.notification?.actions.filter(a => a.identifier !== "default") ?? [];
    }

    /// Takes the toast of `entry` off the screen; the notification stays in the history,
    /// unless its sender marked it transient.
    function endToast(entry: var): void {
        root.toastEntries = root.toastEntries.filter(e => e.id !== entry.id);
        if (entry.notification?.transient)
            entry.notification.expire();
    }

    /// Runs `entry`'s action `action` (one of its notification's actions). Quickshell then
    /// dismisses the notification unless its sender marked it resident (v0.3.2 docs,
    /// NotificationAction.invoke).
    function invoke(entry: var, action: NotificationAction): void {
        console.debug(Log.notifications, "action run for " + entry.notification?.appName);
        action.invoke();
    }

    /// Dismisses `entry`: off the screen and out of the history.
    function dismiss(entry: var): void {
        entry.notification?.dismiss();
    }

    /// Dismisses every notification in the history.
    function clearAll(): void {
        for (const e of root.entries.slice())
            e.notification.dismiss();
    }

    // Adds a new notification to the history and shows, holds or files it.
    function receive(n: Notification): void {
        const entry = {
            "id": n.id,
            "notification": n,
            "time": new Date()
        };
        n.closed.connect(() => root.forget(n.id));
        const capped = NotificationModel.capHistory([entry].concat(root.entries.filter(e => e.id !== n.id)), Tokens.notificationHistoryLimit);
        root.entries = capped.kept;
        for (const old of capped.dropped)
            old.notification.expire();
        const what = NotificationModel.arrival(n.urgency === NotificationUrgency.Critical, root.doNotDisturb, root.autoQuiet);
        console.debug(Log.notifications, "from " + n.appName + ": " + what + ", " + root.entries.length + " in history");
        if (what === "show")
            root.showToast(entry);
        else if (what === "hold")
            root.held = root.held.concat([entry]);
    }

    // Shows `entry` as a toast, replacing an earlier toast of the same notification, and
    // keeping no more than the toast limit on screen.
    function showToast(entry: var): void {
        const others = root.toastEntries.filter(e => e.id !== entry.id);
        root.toastEntries = NotificationModel.release(others.concat([entry]), Tokens.notificationToastLimit);
    }

    // Removes a closed notification from everywhere.
    function forget(id: int): void {
        root.entries = root.entries.filter(e => e.id !== id);
        root.toastEntries = root.toastEntries.filter(e => e.id !== id);
        root.held = root.held.filter(e => e.id !== id);
    }

    // After a shell reload the server still tracks the notifications it had (keepOnReload),
    // but doesn't announce them again: rebuild the history from them. Their arrival times
    // are lost, so they count as arriving now.
    Component.onCompleted: {
        // qmllint disable missing-property
        // trackedNotifications is Quickshell's ObjectModel, whose `values` list is in the
        // installed quickshell-core.qmltypes; the linter doesn't follow the type across modules.
        const tracked = server.trackedNotifications.values;
        // qmllint enable missing-property
        for (const n of tracked) {
            n.closed.connect(() => root.forget(n.id));
            root.entries = [
                {
                    "id": n.id,
                    "notification": n,
                    "time": new Date()
                }
            ].concat(root.entries);
        }
        if (root.entries.length > 0)
            console.info(Log.notifications, "kept " + root.entries.length + " notification(s) across a reload");
    }
    onAutoQuietChanged: {
        if (root.autoQuiet || root.held.length === 0)
            return;
        console.debug(Log.notifications, "fullscreen ended, showing " + Math.min(root.held.length, Tokens.notificationToastLimit) + " of " + root.held.length + " held");
        for (const e of NotificationModel.release(root.held, Tokens.notificationToastLimit))
            root.showToast(e);
        root.held = [];
    }

    NotificationServer {
        id: server

        // The history survives a shell reload (a config edit in development).
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        // Plain text only: a body is shown as text, never as markup or links.
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false
        onNotification: n => {
            n.tracked = true;
            root.receive(n);
        }
    }
}
