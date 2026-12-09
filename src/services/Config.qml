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

    /// How the file was last read: "unknown" (not yet), "loaded", "missing" (no file) or
    /// "failed" (it exists but can't be read).
    property string readState: "unknown"
    /// Internal: changes waiting for the file to be read again first, each { key, value,
    /// remove }. A change while the file seems missing waits: it may have been made since
    /// (the watcher misses a folder made after start-up), and it must not be written over.
    property var queued: []
    /// Internal: the newest text to write, or "" when the file holds every change. FileView
    /// writes in the background and its text() is the old file's until then, so changes
    /// build on this.
    property string writing: ""
    /// Internal: the text FileView is writing now, or "". One write at a time: a second
    /// setText() while one runs waits for it on the render thread.
    property string inFlight: ""
    /// Internal: the text last applied, or null; a reload of the same text (the watcher
    /// seeing the shell's own write) changes nothing.
    property var appliedText: null

    /// Emitted after every (re)load, with the number of problems that were logged.
    signal reloaded(int warningCount)
    /// Emitted when a change can't be saved after set() or reset() returned, with the
    /// reason worded to follow "The config file" ("couldn't be written (…)").
    signal refused(string reason)

    /// Sets `key` (dotted, as docs/config.md names it) to `value` in the file, keeping the
    /// rest of the file, and applies it. Returns "" or why the file can't be changed, worded
    /// to follow "The config file" ("isn't valid JSON (…)"); a later failure is `refused`.
    function set(key: string, value: var): string {
        return root.change({
            "key": key,
            "value": value,
            "remove": false
        });
    }

    /// Removes `key` from the file, so its default applies. Returns "" or why the file can't
    /// be changed; a later failure is `refused`.
    function reset(key: string): string {
        return root.change({
            "key": key,
            "value": null,
            "remove": true
        });
    }

    /// Internal: makes change `change` now, or after reading the file again.
    function change(change: var): string {
        if (root.readState === "failed")
            return qsTr("can't be read");
        if (root.writing === "" && root.readState !== "loaded") {
            root.queued = root.queued.concat([change]);
            if (root.queued.length === 1)
                file.reload();
            return "";
        }
        return root.make(change);
    }

    /// Internal: makes the changes that waited for the file to be read.
    function makeQueued(): void {
        const changes = root.queued;
        root.queued = [];
        for (const change of changes) {
            const reason = root.readState === "failed" ? qsTr("can't be read") : root.make(change);
            if (reason !== "")
                root.refused(reason);
        }
    }

    /// Internal: applies change `change` (ConfigEdit) to the newest text and has it written.
    function make(change: var): string {
        const base = root.writing !== "" ? root.writing : root.readState === "loaded" ? file.text() : null;
        const result = change.remove ? ConfigEdit.reset(base, change.key) : ConfigEdit.set(base, change.key, change.value);
        if (result.error !== "") {
            console.warn(Log.config, "not changing " + change.key + ": the config file " + result.error);
            return result.error;
        }
        if (!result.changed)
            return "";
        console.info(Log.config, "changing " + change.key + " for Settings");
        root.writing = result.text;
        root.apply(result.text);
        writeLater.restart();
        return "";
    }

    /// Internal: starts writing the newest text, unless a write runs (onSaved goes on).
    function flush(): void {
        if (root.inFlight !== "" || root.writing === "")
            return;
        // setText() of the text FileView already holds does nothing, not even saved().
        if (root.readState === "loaded" && root.writing === file.text()) {
            root.writing = "";
            return;
        }
        root.inFlight = root.writing;
        file.setText(root.inFlight);
    }

    /// Internal: reads the file again, unless a change is being written (its save reads it).
    function reread(): void {
        if (root.inFlight === "" && root.writing === "")
            file.reload();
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
        if (text === root.appliedText)
            return;
        root.appliedText = text;
        const result = Schema.parse(text);
        for (const w of result.warnings)
            console.warn(Log.config, (w.key === "" ? "config file" : w.key) + ": " + w.reason);
        root.current = result.config;
        console.info(Log.config, (text.trim() === "" ? "empty config file " : "loaded ") + root.path + (result.warnings.length > 0 ? " with " + result.warnings.length + " problem(s)" : ""));
        root.reloaded(result.warnings.length);
    }

    /// Falls back to defaults after a FileViewError; a missing file is normal and logged as info.
    function applyFailure(error: int) {
        root.appliedText = null;
        root.current = Schema.defaults();
        root.readState = error === FileViewError.FileNotFound ? "missing" : "failed";
        if (error === FileViewError.FileNotFound)
            console.info(Log.config, "no config file at " + root.path + ", using defaults");
        else
            console.warn(Log.config, "cannot read " + root.path + " (" + FileViewError.toString(error) + "), using defaults");
        root.reloaded(error === FileViewError.FileNotFound ? 0 : 1);
    }

    // Writes after the changes of one event, as one.
    Timer {
        id: writeLater

        interval: 0
        onTriggered: root.flush()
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
            // While a newer change waits to be written, what's read is older than what shows.
            if (root.writing === "")
                root.apply(file.text());
            root.makeQueued();
        }
        onLoadFailed: error => {
            root.applyFailure(error);
            root.makeQueued();
        }
        // FileView emits saved and saveFailed before it lets go of the finished write, so a
        // setText() or reload() made inside them is dropped: both wait for the next turn.
        onSaved: {
            const done = root.inFlight;
            root.inFlight = "";
            root.readState = "loaded";
            if (root.writing !== done) {
                writeLater.restart();
                return;
            }
            root.writing = "";
            // Reading it back also watches the file again, which a file made by this write
            // in a folder made after start-up wasn't.
            Qt.callLater(root.reread);
        }
        onSaveFailed: error => {
            root.inFlight = "";
            root.writing = "";
            console.warn(Log.config, "cannot write " + root.path + " (" + FileViewError.toString(error) + ")");
            root.refused(qsTr("couldn't be written (%1)").arg(FileViewError.toString(error)));
            // Back to what the file holds: the change isn't there.
            Qt.callLater(root.reread);
        }
    }
}
