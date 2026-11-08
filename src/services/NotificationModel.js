.pragma library

// NotificationModel: the notification system's pure logic, kept apart from Quickshell so
// qmltestrunner can test it. services/Notifications.qml feeds it and the notification
// surfaces show the result. It decides when a card says "2 min" or "yesterday", how long a
// toast stays, what Do Not Disturb does with a new notification, how the history is grouped
// by app, and how long the history grows.

const MINUTE = 60 * 1000;
const HOUR = 60 * MINUTE;

/**
 * Returns how long ago `then` was, as a card's corner shows it: "now" under a minute, "N min"
 * under an hour, "N h" earlier the same day, "yesterday", then the day and month in `locale`
 * ("6 Dec"). `then` and `now` are Dates.
 */
function relativeTime(then, now, locale) {
    const ago = now.getTime() - then.getTime();
    if (ago < MINUTE)
        return qsTr("now");
    if (ago < HOUR)
        return qsTr("%1 min").arg(Math.floor(ago / MINUTE));
    if (sameDay(then, now))
        return qsTr("%1 h").arg(Math.floor(ago / HOUR));
    const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
    if (sameDay(then, yesterday))
        return qsTr("yesterday");
    return then.toLocaleDateString(locale, "d MMM");
}

/** Returns true if Dates `a` and `b` fall on the same calendar day. */
function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

/**
 * Returns how many milliseconds a toast stays on screen, or 0 for "until dismissed". A
 * critical notification stays. Otherwise the sender's timeout counts (`requestedMs`, as the
 * notification protocol defines it: negative for "the server decides", 0 for "never"), and
 * the server's choice is `defaultMs`.
 */
function toastDuration(requestedMs, critical, defaultMs) {
    if (critical || requestedMs === 0)
        return 0;
    return requestedMs > 0 ? requestedMs : defaultMs;
}

/**
 * Returns what happens to a new notification: "show" as a toast, "hold" until the quiet time
 * ends, or "history" (straight into the history, no toast). `autoQuiet` is the automatic Do
 * Not Disturb while a fullscreen window shows: everything is held, critical included, so a
 * game is never covered, and shown when it ends. `manualQuiet` is the user's Do Not Disturb:
 * only critical notifications still show; the rest wait in the history.
 */
function arrival(critical, manualQuiet, autoQuiet) {
    if (autoQuiet)
        return "hold";
    if (manualQuiet && !critical)
        return "history";
    return "show";
}

/**
 * Returns the held notifications to show when the automatic quiet time ends: the newest
 * `limit` of `held` (oldest first, as they arrived), so a long game doesn't end in a wall of
 * toasts. The rest stay in the history.
 */
function release(held, limit) {
    return held.slice(Math.max(0, held.length - limit));
}

/**
 * Returns `entries` (newest first) cut to the newest `limit`, and the ones that fell off:
 * { kept, dropped }.
 */
function capHistory(entries, limit) {
    return {
        "kept": entries.slice(0, limit),
        "dropped": entries.slice(limit)
    };
}

/**
 * Groups history `entries` (newest first) by app: a list of { appName, entries }, the app
 * with the newest notification first, each group's entries newest first. `appNameOf` returns
 * an entry's app name; entries without one group under "".
 */
function group(entries, appNameOf) {
    const groups = [];
    const byApp = {};
    for (const e of entries) {
        const app = appNameOf(e) ?? "";
        if (!Object.prototype.hasOwnProperty.call(byApp, app)) {
            byApp[app] = {
                "appName": app,
                "entries": []
            };
            groups.push(byApp[app]);
        }
        byApp[app].entries.push(e);
    }
    return groups;
}

/**
 * Returns the name of Greige's icon for a notification's sender when it's one of the pinned
 * apps, or "". `pinned` is the dock's list of { app, icon }. The sender is matched by its
 * desktop entry and its app name, ignoring case and a reverse-DNS prefix, so the app name
 * "KWrite" matches the pinned "org.kde.kwrite".
 */
function slotIcon(pinned, desktopEntry, appName) {
    const lower = v => String(v ?? "").toLowerCase();
    const last = v => lower(v).split(".").pop();
    const wanted = [desktopEntry, appName].map(lower).filter(v => v !== "");
    for (const p of pinned) {
        if (!p.icon)
            continue;
        if (wanted.some(w => w === lower(p.app) || last(w) === last(p.app)))
            return p.icon;
    }
    return "";
}

/**
 * Returns true if a notification from `appName` with icon `appIcon` goes straight to the
 * history, without a toast: CachyOS's updater (cachy-update, its arch-update --check) saying
 * updates are available, which the shell's own updates card already says. It's matched on
 * the app name and the icon it sends (notify-send -a Cachy-Update -n
 * cachy-update_updates-available…, /usr/share/arch-update/lib/notification.sh), never on its
 * text, which is translated.
 */
function fileQuietly(appName, appIcon) {
    return appName === "Cachy-Update" && appIcon.startsWith("cachy-update_updates-available");
}
