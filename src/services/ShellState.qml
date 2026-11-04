pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "StateModel.js" as StateModel

// ShellState: what the shell remembers by itself between runs, as opposed to the user's settings
// in config.json, which the shell never writes: Do Not Disturb and the night light switch.
// It lives in $XDG_STATE_HOME/greige/state.json (GREIGE_STATE_FILE overrides it, so test and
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
    /// Internal: the state as a plain object (see StateModel.js). A var for that reason.
    property var current: StateModel.defaults()
    /// Internal: true once the file has been read (or found missing). A change made before
    /// then is written once it has, so the file's own values aren't lost to the defaults.
    property bool ready: false
    /// Internal: a change is waiting for the first read to finish before it's written.
    property bool pendingWrite: false

    /// Returns the state file path: GREIGE_STATE_FILE, else $XDG_STATE_HOME/greige/state.json.
    function resolvePath(): string {
        const override = Quickshell.env("GREIGE_STATE_FILE");
        if (override)
            return override;
        // The XDG spec says to ignore a relative XDG_STATE_HOME.
        const xdg = Quickshell.env("XDG_STATE_HOME");
        const base = (xdg && xdg.startsWith("/")) ? xdg : Quickshell.env("HOME") + "/.local/state";
        return base + "/greige/state.json";
    }

    /// Turns Do Not Disturb on or off and remembers it.
    function setDoNotDisturb(on: bool): void {
        root.change("doNotDisturb", on);
    }

    /// Turns the night light on or off and remembers it.
    function setNightLight(on: bool): void {
        root.change("nightLight", on);
    }

    // Sets `key` to `value` and writes the file, or marks the write for after the first read.
    function change(key: string, value: bool): void {
        if (root.current[key] === value)
            return;
        const next = Object.assign({}, root.current);
        next[key] = value;
        root.current = next;
        console.info(Log.state, key + " " + (value ? "on" : "off"));
        if (root.ready)
            root.write();
        else
            root.pendingWrite = true;
    }

    // Writes the current state.
    function write(): void {
        file.setText(StateModel.serialize(root.current));
    }

    // Applies the file's state under changes already made, then writes those if any.
    function finishRead(read: var): void {
        root.current = root.pendingWrite ? root.current : read;
        root.ready = true;
        if (root.pendingWrite) {
            root.pendingWrite = false;
            root.write();
        }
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
