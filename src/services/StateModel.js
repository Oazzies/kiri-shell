.pragma library
.import "LauncherModel.js" as LauncherModel

// StateModel: reads and writes the shell's state file (services/ShellState.qml), kept apart from
// Quickshell so qmltestrunner can test it. The state is what the shell remembers by itself
// between runs, as opposed to the user's settings in config.json: Do Not Disturb, the night
// light switch, the Dusk theme switch, the app icon style switch, the launcher's recently
// used apps, the apps pinned to the dock, and whether the screen is locked and in which boot
// (so a shell that crashed while locked locks again when it restarts, but a fresh boot
// doesn't). A bad file never stops the
// shell: each problem is reported and its value falls back to the default.

/** The state file's format version. */
const VERSION = 1;

/** The most apps the dock keeps pinned; the dock has no room for more on a 1080p screen. */
const PINNED_LIMIT = 30;

// The app icon style switch's values: "" is none (the config decides).
const ICON_STYLES = ["", "kiri", "apps"];

// A boot ID as /proc/sys/kernel/random/boot_id gives it (a UUID), or "" for none.
const BOOT_ID = /^(?:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?$/;

/** Returns the state the shell starts with when there is no file: everything off. */
function defaults() {
    return {
        "doNotDisturb": false,
        "nightLight": false,
        "dusk": false,
        "appIconStyle": "",
        "appIconStyleConfig": "",
        "locked": false,
        "lockedBoot": "",
        "recentApps": [],
        "pinnedApps": []
    };
}

/**
 * Returns `value` as a recently used apps list: desktop entry IDs, latest first, without
 * repeats or blanks, at most LauncherModel.RECENT_LIMIT. Returns null if it isn't a list.
 */
function recentApps(value) {
    if (!Array.isArray(value))
        return null;
    const ids = [];
    for (const v of value) {
        if (typeof v === "string" && v.trim() !== "" && ids.indexOf(v) < 0)
            ids.push(v);
    }
    return ids.slice(0, LauncherModel.RECENT_LIMIT);
}

/**
 * Returns `value` as the dock's pinned apps: desktop entry IDs in dock order, without
 * repeats or blanks, at most PINNED_LIMIT. Returns null if it isn't a list.
 */
function pinnedApps(value) {
    if (!Array.isArray(value))
        return null;
    const ids = [];
    for (const v of value) {
        if (typeof v === "string" && v.trim() !== "" && ids.indexOf(v) < 0)
            ids.push(v);
    }
    return ids.slice(0, PINNED_LIMIT);
}

/**
 * Parses state file `text`. Returns { state, warnings }, where warnings is a list of
 * { key, reason } for each value that was replaced by its default ("" for the whole file).
 */
function parse(text) {
    const state = defaults();
    const warnings = [];
    let raw;
    try {
        raw = JSON.parse(text);
    } catch (e) {
        warnings.push({
            "key": "",
            "reason": "not valid JSON (" + e.message + "), using defaults"
        });
        return {
            "state": state,
            "warnings": warnings
        };
    }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        warnings.push({
            "key": "",
            "reason": "not a JSON object, using defaults"
        });
        return {
            "state": state,
            "warnings": warnings
        };
    }
    if (raw.version !== undefined && raw.version !== VERSION)
        warnings.push({
            "key": "version",
            "reason": "unknown version " + JSON.stringify(raw.version) + ", reading it as version " + VERSION
        });
    for (const key of ["doNotDisturb", "nightLight", "dusk", "locked"]) {
        if (raw[key] === undefined)
            continue;
        if (typeof raw[key] === "boolean")
            state[key] = raw[key];
        else
            warnings.push({
                "key": key,
                "reason": "expected true or false, got " + JSON.stringify(raw[key]) + ", using " + state[key]
            });
    }
    for (const key of ["appIconStyle", "appIconStyleConfig"]) {
        if (raw[key] === undefined)
            continue;
        if (ICON_STYLES.includes(raw[key]))
            state[key] = raw[key];
        else
            warnings.push({
                "key": key,
                "reason": "expected \"kiri\", \"apps\" or \"\", got " + JSON.stringify(raw[key]) + ", following the config"
            });
    }
    if (raw.lockedBoot !== undefined) {
        if (typeof raw.lockedBoot === "string" && BOOT_ID.test(raw.lockedBoot))
            state.lockedBoot = raw.lockedBoot;
        else
            warnings.push({
                "key": "lockedBoot",
                "reason": "expected a boot ID, got " + (raw.lockedBoot === null ? "null" : typeof raw.lockedBoot) + ", using none"
            });
    }
    if (raw.recentApps !== undefined) {
        const ids = recentApps(raw.recentApps);
        if (ids === null)
            warnings.push({
                "key": "recentApps",
                "reason": "expected a list of app IDs, got " + (raw.recentApps === null ? "null" : typeof raw.recentApps) + ", using none"
            });
        else
            state.recentApps = ids;
    }
    if (raw.pinnedApps !== undefined) {
        const ids = pinnedApps(raw.pinnedApps);
        if (ids === null)
            warnings.push({
                "key": "pinnedApps",
                "reason": "expected a list of app IDs, got " + (raw.pinnedApps === null ? "null" : typeof raw.pinnedApps) + ", using none"
            });
        else
            state.pinnedApps = ids;
    }
    return {
        "state": state,
        "warnings": warnings
    };
}

/** Returns the file text for `state`. */
function serialize(state) {
    return JSON.stringify({
        "version": VERSION,
        "doNotDisturb": state.doNotDisturb === true,
        "nightLight": state.nightLight === true,
        "dusk": state.dusk === true,
        "appIconStyle": ICON_STYLES.includes(state.appIconStyle) ? state.appIconStyle : "",
        "appIconStyleConfig": ICON_STYLES.includes(state.appIconStyleConfig) ? state.appIconStyleConfig : "",
        "locked": state.locked === true,
        "lockedBoot": typeof state.lockedBoot === "string" && BOOT_ID.test(state.lockedBoot) ? state.lockedBoot : "",
        "recentApps": recentApps(state.recentApps) ?? [],
        "pinnedApps": pinnedApps(state.pinnedApps) ?? []
    }, null, 2) + "\n";
}
