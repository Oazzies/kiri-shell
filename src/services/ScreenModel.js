.pragma library

// ScreenModel: which screen is the main one, the only screen with the bar, dock, clock and
// sun, the popups, launcher, OSD and toasts, and the lock screen's form; the others show
// only the wallpaper, as extensions of the desktop. Kept apart from Quickshell so
// qmltestrunner can test it; services/Screens.qml feeds it.

/**
 * Returns the index in `screens` of the main screen, or -1 when there is none. `screens` is a
 * list of { name, model, x, y }: the connector name (such as "DP-3"), the monitor's model
 * (such as "DELL U2720Q") and its place in the layout. `wanted` is the config's
 * screens.main: a connector name or a model, matched exactly, the name first. With "" or no
 * match (a monitor that isn't plugged in), the leftmost screen is main, the top one of two
 * at the same x, and the first of two at the same place.
 */
function mainIndex(screens, wanted) {
    if (!Array.isArray(screens) || screens.length === 0)
        return -1;
    const want = typeof wanted === "string" ? wanted.trim() : "";
    if (want !== "") {
        for (const field of ["name", "model"]) {
            const i = screens.findIndex(s => s[field] === want);
            if (i >= 0)
                return i;
        }
    }
    let best = 0;
    for (let i = 1; i < screens.length; i++) {
        const s = screens[i], b = screens[best];
        if (s.x < b.x || (s.x === b.x && s.y < b.y))
            best = i;
    }
    return best;
}
