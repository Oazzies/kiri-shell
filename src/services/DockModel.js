.pragma library

// DockModel: the dock's pure logic, kept apart from Quickshell so qmltestrunner can test it.
// It builds the list of dock items from the pinned apps and the open windows, and decides
// what a click on an item does. services/Apps.qml feeds it and the dock draws the result.

/** Key prefix for windows that have no desktop entry; they're grouped by their app ID. */
const WINDOW_PREFIX = "window:";

/** Returns the dock key of a window: its desktop entry ID, or a key built from its app ID. */
function windowKey(entryId, appId) {
    if (entryId)
        return entryId;
    return WINDOW_PREFIX + String(appId || "").toLowerCase();
}

/**
 * Builds the dock items. `pinned` is a list of { app, icon } (installed apps only, in
 * order). `windows` is a list of { key, ref } in the order the windows opened, where key comes
 * from windowKey() and ref is the window itself. It returns a list of
 * { key, app, icon, pinned, windows }: pinned apps first, in their order, then every other app
 * with an open window, in the order its first window opened. `windows` holds the refs.
 */
function build(pinned, windows) {
    const items = [];
    const byKey = {};
    for (const p of pinned) {
        if (Object.prototype.hasOwnProperty.call(byKey, p.app))
            continue;
        const item = {
            "key": p.app,
            "app": p.app,
            "icon": p.icon ?? null,
            "pinned": true,
            "windows": []
        };
        byKey[p.app] = item;
        items.push(item);
    }
    for (const w of windows) {
        if (!Object.prototype.hasOwnProperty.call(byKey, w.key)) {
            const item = {
                "key": w.key,
                "app": w.key.startsWith(WINDOW_PREFIX) ? "" : w.key,
                "icon": null,
                "pinned": false,
                "windows": []
            };
            byKey[w.key] = item;
            items.push(item);
        }
        byKey[w.key].windows.push(w.ref);
    }
    return items;
}

/**
 * Decides what a click on a dock item does, the way Windows' taskbar does. `count` is how
 * many windows the item has and `active` is the index of the focused one among them, or -1.
 * It returns { action, index }, where action is "launch", "activate" or "minimize":
 * - no window: launch the app;
 * - one window: minimise it if it's focused, otherwise bring it up;
 * - several: bring up the one after the focused one (wrapping), or the first.
 */
function clickAction(count, active) {
    if (count <= 0)
        return {
            "action": "launch",
            "index": -1
        };
    if (count === 1)
        return {
            "action": active === 0 ? "minimize" : "activate",
            "index": 0
        };
    return {
        "action": "activate",
        "index": active >= 0 && active < count ? (active + 1) % count : 0
    };
}
