pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Session: who is logged in, and logging out, restarting or powering off (the footers of quick
// settings, the launcher and the lock screen). Restart, power off and suspend run
// `systemctl reboot`, `systemctl poweroff` and `systemctl suspend`, which ask logind
// (systemd's session manager) over D-Bus; polkit lets the user of an active local session do
// that without a password.
// The real session is the one scripts/install sets up, which marks it with KIRI_SESSION=uwsm
// in labwc's environment; uwsm (the tool that runs labwc as a systemd user session) ends it
// with `uwsm stop`. Anywhere else is a development session inside the owner's desktop:
// Log out quits the shell and ends only its own labwc (`labwc --exit`, which signals
// $LABWC_PID, the labwc that started the shell), and Restart, Power off and Sleep are
// unavailable, so testing never restarts, powers off or suspends the machine. A command that
// fails says so in a toast.
Singleton {
    id: root

    /// True in the installed session, false in a development one. The dev scripts mark their
    /// sessions with KIRI_DEV=1 (scripts/lib/common.sh), which wins over an inherited
    /// KIRI_SESSION, so a nested session can never end or power off the real one.
    readonly property bool realSession: Quickshell.env("KIRI_SESSION") === "uwsm" && Quickshell.env("KIRI_DEV") !== "1"
    /// True when Log out can work: the real session, or a labwc that started the shell.
    readonly property bool canLogOut: root.realSession || (Quickshell.env("LABWC_PID") ?? "") !== ""
    /// True when Power off is offered: the real session only.
    readonly property bool canPowerOff: root.realSession
    /// True when Restart is offered: the real session only.
    readonly property bool canRestart: root.realSession
    /// True when Sleep (suspend) is offered: the real session only.
    readonly property bool canSuspend: root.realSession
    /// The session button waiting for its confirming press, on the launcher or the lock
    /// screen: "logout" (the launcher's profile menu), "restart", "shutdown" or "".
    readonly property string armed: root.armedAction
    /// Internal: the state behind `armed`.
    property string armedAction: ""
    /// The user's name as shown: the full name from the account, else the login name.
    readonly property string userName: root.fullName || (Quickshell.env("USER") ?? "")
    /// Internal: the account's full name, once read.
    property string fullName: ""

    /// Ends the session: the real one through uwsm, a development one by stopping its labwc.
    function logOut(): void {
        if (!root.canLogOut)
            return;
        console.info(Log.session, "log out requested");
        if (root.realSession) {
            root.run(["uwsm", "stop"], qsTr("Couldn't log out"));
            return;
        }
        // The shell quits first and labwc follows: a labwc that exits under a running shell
        // breaks its Wayland connection, and Quickshell 0.3.2 crashes reconnecting (seen in
        // a test session). The signal is sent from a detached process, so it outlives the
        // shell; LABWC_PID comes with the environment.
        Quickshell.execDetached(["sh", "-c", "sleep \"$1\"; exec labwc --exit", "sh", String(Tokens.devLogOutDelay / 1000)]);
        Qt.quit();
    }

    /// Powers the machine off. Only in the real session.
    function powerOff(): void {
        if (!root.canPowerOff)
            return;
        console.info(Log.session, "power off requested");
        root.run(["systemctl", "poweroff"], qsTr("Couldn't power off"));
    }

    /// Log out, Restart or Shut down ("logout", "restart" or "shutdown") from a button that
    /// asks twice: the first press arms it for Tokens.sessionConfirmWindow, a second one
    /// within that time runs it, unless it comes within Tokens.sessionConfirmGuard (a
    /// double-click or a held key). Does nothing where the session can't run it.
    function press(action: string): void {
        if (action === "logout" ? !root.canLogOut : action === "restart" ? !root.canRestart : action === "shutdown" ? !root.canPowerOff : true)
            return;
        if (root.armedAction !== action) {
            root.armedAction = action;
            disarmTimer.restart();
            guardTimer.restart();
            return;
        }
        if (guardTimer.running)
            return;
        root.disarm();
        if (action === "logout")
            root.logOut();
        else if (action === "restart")
            root.restart();
        else
            root.powerOff();
    }

    /// Lets go of an armed power button.
    function disarm(): void {
        disarmTimer.stop();
        root.armedAction = "";
    }

    /// Suspends the machine. Only in the real session. Lock first (services/Lock.qml's
    /// sleep() does both).
    function suspend(): void {
        if (!root.canSuspend)
            return;
        console.info(Log.session, "suspend requested");
        root.run(["systemctl", "suspend"], qsTr("Couldn't go to sleep"));
    }

    /// Restarts the machine. Only in the real session.
    function restart(): void {
        if (!root.canRestart)
            return;
        console.info(Log.session, "restart requested");
        root.run(["systemctl", "reboot"], qsTr("Couldn't restart"));
    }

    // Runs `command`, toasting `failure` with the reason if it fails. A second click while
    // one runs is ignored: restarting it would misreport the first as never started.
    function run(command: list<string>, failure: string): void {
        if (action.running)
            return;
        action.failure = failure;
        action.started = false;
        action.command = command;
        action.running = true;
    }

    Process {
        id: action

        /// The toast's title if the command fails.
        property string failure: ""
        /// True once the command has started; a run that ends without it never found the
        /// program.
        property bool started: false

        stdout: StdioCollector {}
        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            if (code === 0)
                return;
            const reason = actionErr.text.trim().split("\n").pop() || qsTr("%1 exited with code %2").arg(action.command[0]).arg(code);
            console.warn(Log.session, action.command.join(" ") + " failed: " + reason);
            Notifications.post(action.failure, reason, "alerts");
        }
        onStarted: action.started = true
        // A missing program never starts or exits (seen in Quickshell 0.3.2); say so rather
        // than nothing.
        onRunningChanged: {
            if (!action.running && !action.started) {
                console.warn(Log.session, action.command[0] + " is not installed");
                Notifications.post(action.failure, qsTr("%1 is not installed").arg(action.command[0]), "alerts");
            }
        }
    }

    // The full name is the account's GECOS field, up to its first comma.
    Process {
        running: true
        command: ["getent", "passwd", Quickshell.env("USER") ?? ""]
        stdout: StdioCollector {
            id: passwd
        }
        stderr: StdioCollector {}
        onExited: code => {
            if (code === 0)
                root.fullName = (passwd.text.split(":")[4] ?? "").split(",")[0].trim();
        }
    }

    Timer {
        id: disarmTimer

        interval: Tokens.sessionConfirmWindow
        onTriggered: root.armedAction = ""
    }

    // Runs only just after arming; see press().
    Timer {
        id: guardTimer

        interval: Tokens.sessionConfirmGuard
    }
}
