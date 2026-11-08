pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ClipboardModel.js" as ClipboardModel
import qs.theme

// Clipboard: the clipboard history behind the bar's clipboard popup. Quickshell can't watch
// the clipboard itself, so `wl-paste --watch cliphist store` does: wl-paste (wl-clipboard)
// sees each copy through the compositor's data-control protocol and hands it to cliphist,
// which keeps the newest clipboard.maxItems entries in its database (~/.cache/cliphist/db;
// GREIGE_CLIPHIST_DB in development and tests). cliphist skips what password managers mark
// as sensitive. Picking an entry decodes it back onto the clipboard with wl-copy. The watcher
// is restarted if it stops, but not in a loop. What was copied is never logged, not even its
// length; only the watcher's lifecycle is. The list format is in ClipboardModel.js.
Singleton {
    id: root

    /// True while the history is being kept: the watcher runs.
    readonly property bool available: watcher.running && root.failure === ""
    /// Why there's no history, or "".
    readonly property string problem: root.failure
    /// The entries, newest first, as ClipboardModel.parse gives them; filled by refresh().
    /// A var: plain objects.
    readonly property var entries: root.listed

    // QML has no private properties; only this file writes these.
    /// Internal: the entries behind `entries`.
    property var listed: []
    /// Internal: the reason behind `problem`.
    property string failure: ""
    /// Internal: when the watcher last started, in ms, for the restart rule.
    property real startedAt: 0
    /// Internal: the watcher is being restarted on purpose (a new history length).
    property bool restarting: false
    /// Internal: a list was asked for while one ran.
    property bool listAgain: false
    /// Internal: the changes waiting for `action`, oldest first: [{ command, failure, reason,
    /// done }]. A var: plain objects.
    property var queue: []
    /// Internal: cliphist's database flag, if a database is set: ["-db-path", path] or [].
    readonly property list<string> dbArgs: Quickshell.env("GREIGE_CLIPHIST_DB") ? ["-db-path", Quickshell.env("GREIGE_CLIPHIST_DB")] : []

    /// Reads the history again, as the popup does when it opens.
    function refresh(): void {
        if (lister.running)
            root.listAgain = true;
        else
            lister.running = true;
    }

    /// Puts entry `id` back on the clipboard; cliphist then lists it first again.
    function copy(id: int): void {
        // Decoded into a private file first: piped straight into wl-copy, a failed decode
        // would leave the clipboard empty. The runtime directory is the user's own tmpfs.
        root.run(["sh", "-c", "id=$1; shift; f=$(mktemp -p \"${XDG_RUNTIME_DIR:-/tmp}\") || exit 1; trap 'rm -f \"$f\"' EXIT; cliphist \"$@\" decode \"$id\" >\"$f\" && wl-copy <\"$f\"", "sh", String(id)].concat(root.dbArgs), qsTr("Couldn't copy that back"), qsTr("It may be gone from the history."), "");
    }

    /// Removes entry `id` from the history.
    function remove(id: int): void {
        root.run(["sh", "-c", "id=$1; shift; printf '%s\\t\\n' \"$id\" | cliphist \"$@\" delete", "sh", String(id)].concat(root.dbArgs), qsTr("Couldn't remove that from the history"), qsTr("It may be gone already."), "");
    }

    /// Empties the history.
    function clear(): void {
        root.run(["cliphist"].concat(root.dbArgs, ["wipe"]), qsTr("Couldn't clear the clipboard history"), qsTr("cliphist couldn't empty its database."), "history cleared");
    }

    // Runs a cliphist `command`; `failure` and `reason` are the toast if it fails, `done` a
    // line logged if it works (or ""). One at a time, in the order asked.
    function run(command: list<string>, failure: string, reason: string, done: string): void {
        root.queue = root.queue.concat([
            {
                "command": command,
                "failure": failure,
                "reason": reason,
                "done": done
            }
        ]);
        root.next();
    }

    // Starts the next queued change, unless one runs.
    function next(): void {
        if (action.running || root.queue.length === 0)
            return;
        const job = root.queue[0];
        root.queue = root.queue.slice(1);
        action.failure = job.failure;
        action.reason = job.reason;
        action.done = job.done;
        action.command = job.command;
        action.running = true;
    }

    // Starts the watcher with the current history length. cliphist's errors go nowhere:
    // they could quote what was copied, and only wl-paste's own reach the log.
    function start(): void {
        root.startedAt = Date.now();
        watcher.command = ["sh", "-c", "command -v wl-paste >/dev/null && command -v cliphist >/dev/null || exit 127; exec wl-paste --watch sh -c 'exec cliphist \"$@\" store 2>/dev/null' sh \"$@\"", "sh"].concat(root.dbArgs, ["-max-items", String(Config.clipboardMaxItems)]);
        watcher.running = true;
    }

    // Says once why there's no history.
    function fail(reason: string): void {
        if (root.failure === "")
            console.warn(Log.clipboard, reason + "; clipboard history unavailable");
        root.failure = reason;
    }

    Component.onCompleted: root.start()

    Connections {
        function onClipboardMaxItemsChanged() {
            // A watcher that gave up gets a fresh start; a running one restarts on exit.
            if (watcher.running) {
                root.restarting = true;
                watcher.running = false;
            } else {
                root.failure = "";
                root.start();
            }
        }

        target: Config
    }

    Process {
        id: watcher

        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: watchErr
        }
        onStarted: console.info(Log.clipboard, "watching the clipboard, keeping " + Config.clipboardMaxItems + " entries")
        onExited: code => {
            if (root.restarting) {
                root.restarting = false;
                root.start();
                return;
            }
            if (code === 127) {
                root.fail("wl-paste or cliphist is not installed");
                return;
            }
            // wl-paste's own errors (no data-control protocol, the compositor gone); start()
            // sends cliphist's elsewhere.
            const reason = watchErr.text.trim().split("\n")[0] || "exit " + code;
            if (Date.now() - root.startedAt > Tokens.clipboardRestartWindow) {
                console.warn(Log.clipboard, "the clipboard watcher stopped (" + reason + "); starting it again");
                root.start();
            } else {
                root.fail("the clipboard watcher keeps stopping (" + reason + ")");
            }
        }
    }

    Process {
        id: lister

        command: ["cliphist"].concat(root.dbArgs, ["-preview-width", String(Tokens.clipboardPreviewChars), "list"])
        stdout: StdioCollector {
            id: listOut
        }
        stderr: StdioCollector {}
        onExited: code => {
            if (code === 0)
                root.listed = ClipboardModel.parse(listOut.text);
            else
                console.warn(Log.clipboard, "listing the history failed (exit " + code + ")");
            if (root.listAgain) {
                root.listAgain = false;
                lister.running = true;
            }
        }
    }

    Process {
        id: action

        /// The toast's title if the command fails.
        property string failure: ""
        /// The toast's text if the command fails.
        property string reason: ""
        /// The line logged if the command works, or "".
        property string done: ""

        stdout: StdioCollector {}
        // Not logged: cliphist's messages can quote an entry.
        stderr: StdioCollector {}
        onExited: code => {
            if (code !== 0) {
                console.warn(Log.clipboard, action.command[0] + " failed (exit " + code + ")");
                Notifications.post(action.failure, action.reason, "clipboard");
            } else if (action.done !== "") {
                console.info(Log.clipboard, action.done);
            }
            root.refresh();
            root.next();
        }
    }
}
