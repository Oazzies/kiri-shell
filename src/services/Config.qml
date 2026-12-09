pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config/ConfigEdit.js" as ConfigEdit
import "../config/ConfigSchema.js" as Schema

// Config: the user's settings, read from $XDG_CONFIG_HOME/kiri-shell/config.json (ADR 0004).
// It reads asynchronously, watches the file and applies changes live. A missing file means
// defaults. Invalid values are logged with their key and reason, then replaced by defaults
// (logic in config/ConfigSchema.js). The shell writes the file only when the Settings window
// changes a setting: one key at a time, keeping the rest of the file (ADR 0011, logic in
// config/ConfigEdit.js).
Singleton {
    id: root

    /// Absolute path of the config file. KIRI_CONFIG_FILE overrides it for development.
    readonly property string path: root.resolvePath()
    /// Whether the wallpaper sun is drawn.
    readonly property bool sunVisible: root.current.desktop.sun.visible
    /// Sun colour as "#RRGGBB" / "#AARRGGBB", or "" to use the theme's sun colour.
    readonly property string sunColor: root.current.desktop.sun.color ?? ""
    /// When the night light turns warm, as "HH:MM".
    readonly property string nightLightFrom: root.current.nightLight.from
    /// When the night light turns back to daylight colour, as "HH:MM".
    readonly property string nightLightTo: root.current.nightLight.to
    /// The night light's warmth in kelvin (lower is warmer).
    readonly property int nightLightTemperature: root.current.nightLight.temperature
    /// The program and arguments "Update now" runs, such as ["ghostty", "-e", "arch-update"].
    readonly property list<string> updatesCommand: root.current.updates.command
    /// Hours between update checks.
    readonly property int updatesInterval: root.current.updates.interval
    /// Whether every animation is reduced to a short fade (the design's reduced-motion setting).
    readonly property bool motionReduced: root.current.motion.reduced
    /// How many entries the clipboard history keeps.
    readonly property int clipboardMaxItems: root.current.clipboard.maxItems
    /// Seconds without input before the screens dim; 0 never dims.
    readonly property int idleDimAfter: root.current.idle.dimAfter
    /// Seconds without input before the screen locks; 0 never locks on idle.
    readonly property int idleLockAfter: root.current.idle.lockAfter
    /// Seconds without input before the computer suspends; 0 never suspends on idle.
    readonly property int idleSuspendAfter: root.current.idle.suspendAfter
    /// The screen that shows the bar, dock and the rest: a connector name or a monitor model,
    /// or "" for the leftmost screen (services/ScreenModel.js).
    readonly property string screensMain: root.current.screens.main
    /// App icons by default: "kiri" for logos in Kiri's style, "apps" for the apps' own
    /// icons. The quick settings switch overrides it until this changes (AppIcons.qml).
    readonly property string iconStyle: root.current.icons.style
    /// Icon fixes by desktop ID (without ".desktop"): "letters", an icon name or an
    /// absolute SVG or PNG path (docs/config.md). A var: a map whose keys are app IDs.
    readonly property var iconOverrides: root.current.icons.apps
    /// The system metrics the bar shows, of "cpu", "ram", "gpu" and "disk"; the bar keeps
    /// its own order.
    readonly property list<string> barMetrics: root.current.bar.metrics
    /// The validated config object (see docs/config.md). It's a var because it's a plain JS object from the schema.
    property var current: Schema.defaults()

    /// How the file was last read: "loaded", "missing" (no file) or "failed" (it exists but
    /// can't be read). Settings changes only a file it read, or makes a missing one.
    property string readState: "missing"
    /// Internal: the text being written, until the write is done. FileView writes in the
    /// background and its text() is the old file's until then, so a second change straight
    /// after a first builds on this instead, or it would undo the first.
    property string writing: ""

    /// Emitted after every (re)load, with the number of problems that were logged.
    signal reloaded(int warningCount)
    /// Emitted when writing a change to the file failed, with the reason.
    signal writeFailed(string reason)

    /// Sets `key` (dotted, as docs/config.md names it) to `value` in the file, keeping the
    /// rest of the file, and applies it. Returns "" or why the file can't be changed, worded
    /// to follow "The config file" ("isn't valid JSON (…)").
    function set(key: string, value: var): string {
        if (root.readState === "failed")
            return qsTr("can't be read");
        return root.write(ConfigEdit.set(root.currentText(), key, value), key);
    }

    /// Removes `key` from the file, so its default applies. Returns "" or why the file can't
    /// be changed.
    function reset(key: string): string {
        if (root.readState === "failed")
            return qsTr("can't be read");
        return root.write(ConfigEdit.reset(root.currentText(), key), key);
    }

    /// Internal: the file's text as the next change should see it, or null with no file.
    function currentText(): var {
        if (root.writing !== "")
            return root.writing;
        return root.readState === "loaded" ? file.text() : null;
    }

    /// Writes an edit's result (ConfigEdit) and applies it at once; the watcher's reload of
    /// the same text changes nothing.
    function write(result: var, key: string): string {
        if (result.error !== "") {
            console.warn(Log.config, "not changing " + key + ": the config file " + result.error);
            return result.error;
        }
        if (!result.changed)
            return "";
        console.info(Log.config, "changing " + key + " for Settings");
        root.writing = result.text;
        file.setText(result.text);
        root.readState = "loaded";
        root.apply(result.text);
        return "";
    }

    /// Returns the config file path: KIRI_CONFIG_FILE, else $XDG_CONFIG_HOME/kiri-shell/config.json.
    function resolvePath(): string {
        const override = Quickshell.env("KIRI_CONFIG_FILE");
        if (override)
            return override;
        // The XDG spec says to ignore a relative XDG_CONFIG_HOME.
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = (xdg && xdg.startsWith("/")) ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/kiri-shell/config.json";
    }

    /// Validates file `text`, logs each problem with its key, and makes the result current.
    function apply(text: string) {
        const result = Schema.parse(text);
        for (const w of result.warnings)
            console.warn(Log.config, (w.key === "" ? "config file" : w.key) + ": " + w.reason);
        root.current = result.config;
        console.info(Log.config, (text.trim() === "" ? "empty config file " : "loaded ") + root.path + (result.warnings.length > 0 ? " with " + result.warnings.length + " problem(s)" : ""));
        root.reloaded(result.warnings.length);
    }

    /// Falls back to defaults after a FileViewError; a missing file is normal and logged as info.
    function applyFailure(error: int) {
        root.current = Schema.defaults();
        root.readState = error === FileViewError.FileNotFound ? "missing" : "failed";
        if (error === FileViewError.FileNotFound)
            console.info(Log.config, "no config file at " + root.path + ", using defaults");
        else
            console.warn(Log.config, "cannot read " + root.path + " (" + FileViewError.toString(error) + "), using defaults");
        root.reloaded(error === FileViewError.FileNotFound ? 0 : 1);
    }

    FileView {
        id: file

        path: root.path
        watchChanges: true
        // Errors are reported through our own category instead of Quickshell's.
        printErrors: false
        onFileChanged: file.reload()
        // Written by write() as a whole new file renamed into place, never half-written.
        atomicWrites: true
        onLoaded: {
            root.readState = "loaded";
            root.apply(file.text());
        }
        onLoadFailed: error => root.applyFailure(error)
        onSaved: root.writing = ""
        onSaveFailed: error => {
            root.writing = "";
            console.warn(Log.config, "cannot write " + root.path + " (" + FileViewError.toString(error) + ")");
            root.writeFailed(FileViewError.toString(error));
        }
    }
}
