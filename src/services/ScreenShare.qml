pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "ShareModel.js" as ShareModel
import qs.theme

// ScreenShare: asks which screen to share when an app wants one. xdg-desktop-portal-wlr runs
// portals/kiri-share-picker, which calls `qs ipc call share pick` with the screens offered
// and the path of a pipe it waits on; the picker cards (popups/SharePicker.qml) show while a
// request is pending, and the chosen name, or an empty line to decline, is written into the
// pipe. IPC signals would avoid the pipe, but Quickshell 0.3.2 warns about every one at start.
// xdpw 0.8.4 waits for the script before it takes another request, so only one is open at a
// time; one arriving anyway declines the one before. A shell that starts (or reloads) while a
// script waits declines that request, as the old shell's cards are gone.
Singleton {
    id: root

    /// True while a request waits for the user.
    readonly property bool pending: root.reply !== ""
    /// The names of the screens offered that the shell has, in the portal's order.
    property list<string> offered: []
    /// The offered screen whose card holds the keyboard.
    property string keyScreen: ""
    /// True while the picker plays its closing fade after an answer; it stays loaded until
    /// it calls closed().
    property bool closing: false
    /// Whether the picker should exist: a request is open, or its cards are fading out.
    readonly property bool loaded: root.pending || root.closing
    /// Internal: the pipe the open request waits on, or "".
    property string reply: ""
    /// Internal: answers waiting to be written, as { text, path }. A var: plain objects.
    property var queue: []
    /// Internal: the folder the picker script's pipes are in (ShareModel.shareFolder), or ""
    /// when there's none, and then every request is refused.
    readonly property string folder: ShareModel.shareFolder(Quickshell.env("KIRI_RUNTIME_DIR") ?? "", Quickshell.env("XDG_RUNTIME_DIR") ?? "")

    /// Shares screen `name`, one of `offered`.
    function share(name: string): void {
        if (!root.pending || root.offered.indexOf(name) < 0)
            return;
        console.info(Log.share, "sharing " + name);
        root.answer(name);
    }

    /// Declines the open request: nothing is shared.
    function decline(): void {
        if (!root.pending)
            return;
        console.info(Log.share, "declined");
        root.answer("");
    }

    /// Called by the picker when its closing fade has finished.
    function closed(): void {
        root.closing = false;
    }

    // Ends the request answered at `path` without writing an answer: the picker script stopped
    // waiting (its time ran out, or the portal ended the request), so its cards go.
    function withdraw(path: string): void {
        if (!root.pending || root.reply !== path)
            return;
        console.info(Log.share, "the request was withdrawn");
        root.closing = root.offered.length > 0;
        root.reply = "";
        root.offered = [];
        root.keyScreen = "";
    }

    // Opens a request for the screens named in `outputs` (one per line), answered at `path`.
    // Returns "asking", or "declined" when nothing will be written to `path`.
    function open(outputs: string, path: string): string {
        if (!ShareModel.replyAllowed(path, root.folder)) {
            console.warn(Log.share, "a share request with an answer path outside the runtime folder was refused");
            return "declined";
        }
        const names = ShareModel.present(ShareModel.names(outputs), Screens.list.map(s => s.name));
        if (names.length === 0) {
            console.warn(Log.share, "a share request offered no screen this shell has; declined");
            return "declined";
        }
        if (root.pending) {
            console.info(Log.share, "a new request replaces the open one, which is declined");
            root.answer("");
        }
        root.reply = path;
        root.offered = names;
        root.keyScreen = ShareModel.keyScreen(names, Windows.active?.screens[0]?.name ?? "");
        console.info(Log.share, "asking which screen to share: " + names.join(", "));
        return "asking";
    }

    // Ends the open request with `text` (a screen name, or "" to decline).
    function answer(text: string): void {
        root.queue = root.queue.concat([
            {
                "text": text,
                "path": root.reply
            }
        ]);
        root.closing = root.offered.length > 0;
        root.reply = "";
        root.offered = [];
        root.keyScreen = "";
        root.next();
    }

    // Writes the next queued answer, unless one is being written.
    function next(): void {
        if (writer.running || root.queue.length === 0)
            return;
        const job = root.queue[0];
        root.queue = root.queue.slice(1);
        writer.shared = job.text !== "";
        // The pipe must still be a pipe (never a file the shell would overwrite); timeout ends
        // the write if the picker script is gone and nobody reads.
        writer.command = ["timeout", String(Tokens.shareWriteTimeout), "sh", "-c", "[ -p \"$2\" ] || exit " + ShareModel.exitNotPipe + "; printf '%s\\n' \"$1\" > \"$2\"", "sh", job.text, job.path];
        writer.running = true;
    }

    Connections {
        // An offered screen unplugged: its card goes; with none left, the request is declined.
        // On Screens, not Quickshell: Screens.list is itself recomputed from Quickshell's
        // screensChanged, and this handler must see the new list.
        function onListChanged() {
            if (!root.pending)
                return;
            const names = ShareModel.present(root.offered, Screens.list.map(s => s.name));
            if (names.length === 0) {
                console.warn(Log.share, "every offered screen is gone; declined");
                root.answer("");
                return;
            }
            root.offered = names;
            if (names.indexOf(root.keyScreen) < 0)
                root.keyScreen = names[0];
        }

        target: Screens
    }

    Process {
        id: writer

        /// Whether the answer being written shares a screen.
        property bool shared: false

        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: writeErr
        }
        onExited: code => {
            if (code !== 0) {
                const why = ShareModel.writeFailure(code, writeErr.text.trim().split("\n")[0]);
                console.warn(Log.share, "couldn't answer the share request: " + why);
                if (writer.shared)
                    Notifications.post(qsTr("Couldn't share the screen"), qsTr("The app's request had already ended."), "display");
            }
            root.next();
        }
    }

    // Declines any request a picker script still waits on from before this shell started: a
    // crash or a reload took its cards. Each pipe in the runtime folder gets an empty line;
    // `timeout` skips a pipe nobody reads any more.
    Process {
        id: sweeper

        command: ["sh", "-c", "[ -d \"$1\" ] || exit 0; exec find \"$1\" -maxdepth 1 -name 'share.*' -type p -exec timeout \"$2\" sh -c 'printf \"\\n\" > \"$1\"' sh {} ';' -print", "sh", root.folder, String(Tokens.shareWriteTimeout)]
        running: root.folder !== ""
        stdout: StdioCollector {
            id: sweepOut

            onStreamFinished: {
                const count = sweepOut.text.split("\n").filter(line => line !== "").length;
                if (count > 0)
                    console.info(Log.share, "declined " + count + " share request(s) left waiting by an earlier shell");
            }
        }
        stderr: StdioCollector {
            id: sweepErr
        }
        onExited: code => {
            if (code !== 0)
                console.warn(Log.share, "couldn't look for share requests left waiting: " + (sweepErr.text.trim().split("\n")[0] || "exit " + code));
        }
    }

    IpcHandler {
        /// Asks which of `outputs` (screen names, one per line) to share, and writes the answer
        /// into the pipe at `reply`, which must be in the share folder ($XDG_RUNTIME_DIR/kiri-shell). Returns
        /// "asking", or "declined" (none of the screens exist, or the path isn't allowed), in
        /// which case nothing is written.
        function pick(outputs: string, reply: string): string {
            return root.open(outputs, reply);
        }

        /// Withdraws the request answered at `reply`: the picker script is no longer waiting.
        function withdraw(reply: string): void {
            root.withdraw(reply);
        }

        target: "share"
    }
}
