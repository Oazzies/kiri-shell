pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "StateModel.js" as StateModel

// ShellState: what the shell remembers by itself between runs, as opposed to the user's settings
// in config.json, which the shell never writes: Do Not Disturb, the night light switch, the
// Dusk theme switch, the launcher's recently used apps, the apps pinned to the dock, and
// whether the screen is locked, and in which boot.
// It lives in $XDG_STATE_HOME/kiri-shell/state.json (KIRI_STATE_FILE overrides it, so test and
// development sessions never touch the real one). Read once at start, asynchronously; written
// atomically on each change. A missing file means defaults; a bad one is logged and replaced
// by defaults on the next write. The format is in StateModel.js.
Singleton {
    id: root

    /// Absolute path of the state file.
    readonly property string path: root.resolvePath()
    /// The user's Do Not Disturb switch.
    readonly property bool doNotDisturb: root.current.doNotDisturb
    /// The night light switch: on means the schedule runs.
    readonly property bool nightLight: root.current.nightLight
    /// The theme switch: on shows Dusk, off the design's Kiri theme (services/Appearance.qml).
    readonly property bool dusk: root.current.dusk
    /// The app icon style switch: "kiri", "apps", or "" to follow config icons.style
    /// (services/AppIcons.qml).
    readonly property string appIconStyle: root.current.appIconStyle
    /// Config icons.style when the switch was flipped: the switch applies only while the
    /// config still says that.
    readonly property string appIconStyleConfig: root.current.appIconStyleConfig
    /// Whether the screen was locked when last written: a shell that starts while this is true
    /// locks again (services/Lock.qml).
    readonly property bool locked: root.current.locked
    /// The boot ID (/proc/sys/kernel/random/boot_id) the screen was locked in, or "" if unknown.
    readonly property string lockedBoot: root.current.lockedBoot
    /// True once the state file has been read (or found missing).
    readonly property bool loaded: root.ready
    /// The launcher's recently used apps, as desktop entry IDs, latest first.
    readonly property list<string> recentApps: root.current.recentApps
    /// The apps pinned to the dock, as desktop entry IDs, in dock order.
    readonly property list<string> pinnedApps: root.current.pinnedApps
    /// Internal: the state as a plain object (see StateModel.js). A var for that reason.
    property var current: StateModel.defaults()
    /// The most apps the dock keeps pinned.
    readonly property int pinnedLimit: StateModel.PINNED_LIMIT
    /// Internal: true once the file has been read (or found missing). A change made before
    /// then is written once it has, so the file's own values aren't lost to the defaults.
    property bool ready: false
    /// Internal: the changes made before the first read finished, { key: value }, laid over
    /// the file's values once it has, then written. A var: a plain object.
    property var early: ({})

    /// Returns the state file path: KIRI_STATE_FILE, else $XDG_STATE_HOME/kiri-shell/state.json.
    function resolvePath(): string {
        const override = Quickshell.env("KIRI_STATE_FILE");
        if (override)
            return override;
        // The XDG spec says to ignore a relative XDG_STATE_HOME.
        const xdg = Quickshell.env("XDG_STATE_HOME");
        const base = (xdg && xdg.startsWith("/")) ? xdg : Quickshell.env("HOME") + "/.local/state";
        return base + "/kiri-shell/state.json";
    }

    /// Turns Do Not Disturb on or off and remembers it.
    function setDoNotDisturb(on: bool): void {
        root.change("doNotDisturb", on);
    }

    /// Turns the night light on or off and remembers it.
    function setNightLight(on: bool): void {
        root.change("nightLight", on);
    }

    /// Turns the Dusk theme on or off and remembers it.
    function setDusk(on: bool): void {
        root.change("dusk", on);
    }

    /// Sets the app icon style switch ("kiri", "apps", or "" to follow the config) and
    /// remembers it, with config icons.style as it is now (`config`).
    function setAppIconStyle(style: string, config: string): void {
        root.change("appIconStyleConfig", config);
        root.change("appIconStyle", style);
    }

    /// Remembers whether the screen is locked, and in which boot (`boot`, "" if unknown).
    function setLocked(on: bool, boot: string): void {
        root.change("lockedBoot", on ? boot : "");
        root.change("locked", on);
    }

    /// Remembers the launcher's recently used apps, latest first.
    function setRecentApps(ids: list<string>): void {
        root.change("recentApps", StateModel.recentApps(Array.from(ids)) ?? []);
    }

    /// Remembers the apps pinned to the dock, in dock order.
    function setPinnedApps(ids: list<string>): void {
        root.change("pinnedApps", StateModel.pinnedApps(Array.from(ids)) ?? []);
    }

    // Sets `key` to `value` (a bool, or a list for recentApps and pinnedApps) and writes the file, or marks
    // the write for after the first read. A var: the value's type depends on the key.
    function change(key: string, value: var): void {
        // Before the first read, `current` holds defaults, not the file's values, so even a
        // change to the default value is kept.
        if (root.ready && JSON.stringify(root.current[key]) === JSON.stringify(value))
            return;
        const next = Object.assign({}, root.current);
        next[key] = value;
        root.current = next;
        // Switches are logged as on or off; the app list only at debug level, without names.
        if (typeof value === "boolean")
            console.info(Log.state, key + " " + (value ? "on" : "off"));
        else
            console.debug(Log.state, key + " changed");
        if (root.ready) {
            root.write();
        } else {
            const early = Object.assign({}, root.early);
            early[key] = value;
            root.early = early;
        }
    }

    // Writes the current state.
    function write(): void {
        file.setText(StateModel.serialize(root.current));
    }

    // Applies the file's state under changes already made, then writes those if any.
    function finishRead(read: var): void {
        const early = root.early;
        root.early = {};
        // An app started before the read goes in front of the file's list rather than
        // replacing it.
        if (early.recentApps !== undefined)
            early.recentApps = StateModel.recentApps(early.recentApps.concat(read.recentApps)) ?? [];
        // The same for an app pinned before the read: it joins the file's pins at the end.
        // Nothing can be unpinned before then, since no pin shows yet.
        if (early.pinnedApps !== undefined)
            early.pinnedApps = StateModel.pinnedApps(read.pinnedApps.concat(early.pinnedApps)) ?? [];
        root.current = Object.assign({}, read, early);
        root.ready = true;
        if (Object.keys(early).length > 0)
            root.write();
    }

    FileView {
        id: file

        path: root.path
        atomicWrites: true
        // Errors are reported through our own category instead of Quickshell's.
        printErrors: false
        onLoaded: {
            const result = StateModel.parse(file.text());
            for (const w of result.warnings)
                console.warn(Log.state, (w.key === "" ? "state file" : w.key) + ": " + w.reason);
            console.info(Log.state, "loaded " + root.path);
            root.finishRead(result.state);
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                console.info(Log.state, "no state file at " + root.path + " yet, using defaults");
            else
                console.warn(Log.state, "cannot read " + root.path + " (" + FileViewError.toString(error) + "), using defaults");
            root.finishRead(StateModel.defaults());
        }
        onSaveFailed: error => console.warn(Log.state, "cannot write " + root.path + " (" + FileViewError.toString(error) + ")")
    }
}
