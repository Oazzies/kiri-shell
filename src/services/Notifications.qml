pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "NotificationModel.js" as NotificationModel
import qs.theme

// Notifications: Kiri's notification server (org.freedesktop.Notifications; no other
// notification daemon may run beside it). It keeps the history the calendar popup lists, the
// toasts on screen, and Do Not Disturb: the user's switch, and an automatic one while a
// fullscreen window shows, which holds new notifications and shows them when it ends. If
// another server already owns the name, Quickshell logs one warning and takes over when that
// one leaves. The shell posts its own messages here too (an app that didn't start), shown and
// kept like any other, including cards with buttons (the updates card). CachyOS's own "updates
// available" notice goes to the history without a toast, since the updates card says it
// already. What a notification says is never logged (CLAUDE.local.md); only counts and app
// names, at debug level. The rules live in NotificationModel.js.
Singleton {
    id: root

    /// The history, newest first: a list of { id, notification, time, shell }. notification
    /// is Quickshell's Notification, or null for the shell's own messages, which carry
    /// { summary, body, icon, urgent, buttons, handler } in shell instead. time is the Date it
    /// arrived. The functions below read either kind.
    readonly property var history: root.entries
    /// The notifications showing as toasts, oldest first, entries as in `history`.
    readonly property var toasts: root.toastEntries
    /// The user's Do Not Disturb: only critical notifications show as toasts. Remembered in
    /// the state file; change it with setDoNotDisturb().
    readonly property bool doNotDisturb: ShellState.doNotDisturb
    /// True while a fullscreen window shows on any screen, such as a game: new notifications
    /// are held, then shown when it ends.
    readonly property bool autoQuiet: Screens.list.some(s => Windows.hasFullscreen(s))

    // The service's own state. QML has no private properties, so these are writable from
    // outside; only this file writes them. The lists are vars: lists of plain objects.
    /// Internal: the history behind `history`.
    property var entries: []
    /// Internal: the toasts behind `toasts`.
    property var toastEntries: []
    /// Notifications that arrived during the automatic quiet time, oldest first. Written only
    /// here; scripts/test-ui reads it.
    property var held: []
    /// Internal: the next ID for the shell's own messages. They count down from -1, clear of
    /// the server's IDs, which start at 1.
    property int nextShellId: -1
    /// Internal: the IDs of the shell's cards by key (postCard), { key: id }. A var: a plain
    /// object.
    property var cardIds: ({})
    /// Internal: transient notifications to expire once the current handler has returned.
    /// Expiring one inside the server's `notification` signal destroys it without the
    /// `closed` signal this service relies on (seen in Quickshell 0.3.2), leaving a dead
    /// entry in the history.
    property var expiring: []

    // A notification is destroyed once closed, and bindings on a card can run once more
    // before the card goes, so the functions below read it through `?.`.

    /// Turns the user's Do Not Disturb on or off.
    function setDoNotDisturb(on: bool): void {
        ShellState.setDoNotDisturb(on);
    }

    /// Posts a message from the shell itself, such as an app that didn't start: shown as a
    /// toast and kept in the history like a notification. It answers something the user just
    /// did, so it shows through Do Not Disturb, as a critical notification does (a fullscreen
    /// window still holds it). `icon` names one of Kiri's icons.
    function post(summary: string, body: string, icon: string): void {
        root.add({
            "id": root.nextShellId--,
            "notification": null,
            "time": new Date(),
            "shell": {
                "summary": summary,
                "body": body,
                "icon": icon,
                "urgent": true,
                "buttons": [],
                "handler": null
            }
        }, true, false);
    }

    /// Posts or updates a card from the shell with buttons, such as the updates card. One
    /// card per `key`: posting again replaces it in the history. `how` says whether it toasts:
    /// "toast" follows Do Not Disturb like any normal notification, "urgent" shows through it
    /// (it answers something the user just did), "quiet" only files it in the history.
    /// `buttons` is a list of { id, label }, the first drawn as the main one; a button calls
    /// `handler(id)` and closes the card.
    function postCard(key: string, summary: string, body: string, icon: string, buttons: var, handler: var, how: string): void {
        let id = root.cardIds[key];
        if (id === undefined) {
            id = root.nextShellId--;
            const ids = Object.assign({}, root.cardIds);
            ids[key] = id;
            root.cardIds = ids;
        }
        root.add({
            "id": id,
            "notification": null,
            "time": new Date(),
            "shell": {
                "summary": summary,
                "body": body,
                "icon": icon,
                "urgent": how === "urgent",
                "buttons": buttons,
                "handler": handler
            }
        }, how === "urgent", how === "quiet");
    }

    /// Returns true while the shell's card `key` is in the history.
    function hasCard(key: string): bool {
        return root.cardIds[key] !== undefined;
    }

    /// Takes the shell's card `key` away, if it's there.
    function withdraw(key: string): void {
        const id = root.cardIds[key];
        if (id !== undefined)
            root.forget(id);
    }

    /// Returns `entry`'s title.
    function summaryOf(entry: var): string {
        return entry.shell?.summary ?? entry.notification?.summary ?? "";
    }

    /// Returns `entry`'s text, as plain text.
    function bodyOf(entry: var): string {
        return entry.shell?.body ?? entry.notification?.body ?? "";
    }

    /// Returns the name of the app `entry` came from; the shell's own messages say "Kiri".
    function appNameOf(entry: var): string {
        return entry.shell ? "Kiri" : entry.notification?.appName ?? "";
    }

    /// Returns how long the toast of `entry` stays, in milliseconds, or 0 for "until
    /// dismissed".
    function toastDuration(entry: var): int {
        if (entry.shell)
            return Tokens.notificationToastDuration;
        const n = entry.notification;
        if (!n)
            return 0;
        return NotificationModel.toastDuration(n.expireTimeout, n.urgency === NotificationUrgency.Critical, Tokens.notificationToastDuration);
    }

    /// Returns how to draw `entry`'s icon: { image } with a URL for the sender's own picture
    /// (shown as it is), { app, appId, name, categories } with the app's icon name, path or
    /// URL and the app's details (shown in Kiri's style, components/AppIcon.qml), or { icon }
    /// with the name of one of Kiri's icons.
    function iconFor(entry: var): var {
        const n = entry.notification;
        if (!n)
            return {
                "icon": entry.shell?.icon || "app"
            };
        if (n.image !== "")
            return {
                "image": n.image
            };
        // The app's desktop entry, named by the sender: its icon when the notification has
        // none, and its name and categories for the initials.
        const app = Apps.entry(n.desktopEntry);
        const name = n.appIcon !== "" ? n.appIcon : (app?.icon ?? "");
        if (name.startsWith("/") || name.includes("://") || (name !== "" && Quickshell.hasThemeIcon(name)))
            return {
                "app": name,
                "appId": app?.id ?? "",
                "name": app?.name ?? n.appName,
                "categories": Array.from(app?.categories ?? [])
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

    /// Returns the buttons `entry`'s card shows, for either kind of entry: a list of
    /// { label, index }, index being what press() takes.
    function buttonsOf(entry: var): var {
        const labels = entry.shell ? entry.shell.buttons.map(b => b.label) : root.buttonActions(entry).map(a => a.text);
        return labels.map((label, index) => ({
                    "label": label,
                    "index": index
                }));
    }

    /// Does what button `index` of `entry`'s card does: a sender's action, or the shell's
    /// handler, which then closes the card.
    function press(entry: var, index: int): void {
        if (!entry.shell) {
            const action = root.buttonActions(entry)[index];
            if (action)
                root.invoke(entry, action);
            return;
        }
        const button = entry.shell.buttons[index];
        // The card goes once the click that pressed it has finished; its key is freed now,
        // so a handler that posts under the same key makes a new card.
        root.unkey(entry.id);
        const id = entry.id;
        Qt.callLater(() => root.forget(id));
        if (button && typeof entry.shell.handler === "function")
            entry.shell.handler(button.id);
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
        // A notification object that's already gone (its `closed` never arrived) is dropped
        // from the lists directly, so one bad entry can't stop "Clear all".
        if (typeof entry.notification?.dismiss === "function")
            entry.notification.dismiss();
        else
            root.forget(entry.id);
    }

    /// Dismisses every notification in the history.
    function clearAll(): void {
        for (const e of root.entries.slice())
            root.dismiss(e);
    }

    // Adds a notification from the server. After a shell reload the server announces the
    // notifications it kept (keepOnReload) again, marked lastGeneration: they go back into
    // the history without a toast. Their arrival times are lost, so they count as now.
    function receive(n: Notification): void {
        n.closed.connect(() => root.forget(n.id));
        // A sender replacing its notification (replaces_id) updates this object in place,
        // without a new announcement: show it again, as new.
        n.summaryChanged.connect(() => root.addFrom(n, false));
        n.bodyChanged.connect(() => root.addFrom(n, false));
        root.addFrom(n, n.lastGeneration);
    }

    // Adds server notification `n`; `quietly` files it in the history without a toast, as
    // does a notice the shell already gives itself (NotificationModel.fileQuietly).
    function addFrom(n: Notification, quietly: bool): void {
        root.add({
            "id": n.id,
            "notification": n,
            "time": new Date(),
            "shell": null
        }, n.urgency === NotificationUrgency.Critical, quietly || NotificationModel.fileQuietly(n.appName, n.appIcon));
    }

    // Adds `entry` to the history (replacing an earlier entry with its ID) and shows, holds
    // or files it; `quietly` files it.
    function add(entry: var, critical: bool, quietly: bool): void {
        const capped = NotificationModel.capHistory([entry].concat(root.entries.filter(e => e.id !== entry.id)), Tokens.notificationHistoryLimit);
        root.entries = capped.kept;
        for (const old of capped.dropped) {
            if (old.notification)
                old.notification.expire();
            else
                root.forget(old.id);
        }
        root.held = root.held.filter(e => e.id !== entry.id);
        const what = quietly ? "history" : NotificationModel.arrival(critical, root.doNotDisturb, root.autoQuiet);
        console.debug(Log.notifications, "from " + root.appNameOf(entry) + ": " + what + ", " + root.entries.length + " in history");
        if (what === "show")
            root.showToast(entry);
        else if (what === "hold")
            root.held = root.held.concat([entry]);
        else
            root.unshown(entry);
    }

    // Called for `entry` when it won't show as a toast: a transient notification isn't kept.
    function unshown(entry: var): void {
        if (!entry.notification?.transient)
            return;
        root.expiring = root.expiring.concat([entry.notification]);
        Qt.callLater(root.expirePending);
    }

    // Expires the notifications `unshown` queued, those still open.
    function expirePending(): void {
        const pending = root.expiring;
        root.expiring = [];
        for (const n of pending) {
            if (typeof n?.expire === "function")
                n.expire();
        }
    }

    // Returns true if `entry` is a critical notification.
    function isCritical(entry: var): bool {
        return entry.notification?.urgency === NotificationUrgency.Critical;
    }

    // Shows `entry` as a toast, replacing an earlier toast of the same notification, and
    // keeping no more than the toast limit on screen.
    function showToast(entry: var): void {
        const all = root.toastEntries.filter(e => e.id !== entry.id).concat([entry]);
        const kept = NotificationModel.release(all, Tokens.notificationToastLimit);
        root.toastEntries = kept;
        for (const e of all.slice(0, all.length - kept.length))
            root.unshown(e);
    }

    // Frees the card key that names `id`, if any.
    function unkey(id: int): void {
        const key = Object.keys(root.cardIds).find(k => root.cardIds[k] === id);
        if (key === undefined)
            return;
        const ids = Object.assign({}, root.cardIds);
        delete ids[key];
        root.cardIds = ids;
    }

    // Removes a closed notification from everywhere.
    function forget(id: int): void {
        root.unkey(id);
        root.entries = root.entries.filter(e => e.id !== id);
        root.toastEntries = root.toastEntries.filter(e => e.id !== id);
        root.held = root.held.filter(e => e.id !== id);
    }

    onAutoQuietChanged: {
        if (root.autoQuiet || root.held.length === 0)
            return;
        // What Do Not Disturb would show now, newest within the toast limit; the rest stay
        // in the history.
        const held = root.held;
        root.held = [];
        const showing = NotificationModel.release(held.filter(e => NotificationModel.arrival(root.isCritical(e) || e.shell?.urgent === true, root.doNotDisturb, false) === "show"), Tokens.notificationToastLimit);
        console.debug(Log.notifications, "fullscreen ended, showing " + showing.length + " of " + held.length + " held");
        for (const e of held) {
            if (showing.includes(e))
                root.showToast(e);
            else
                root.unshown(e);
        }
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
