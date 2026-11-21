pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.theme

// Lock: the lock screen's state (lock/LockScreen.qml draws it). Locking goes through the
// ext-session-lock protocol: once the shell asks labwc to lock, labwc shows nothing but the
// shell's lock surfaces until the shell unlocks, and if the shell dies while locked the screen
// stays locked. The password is checked by PAM (the system's login checks) with the `login`
// service from /etc/pam.d, the one the text console uses, so the rules there (such as
// pam_faillock's lockout after failed tries) apply here too. A crash never unlocks: the state
// file remembers "locked" and the boot it happened in, and a shell that starts in the same
// boot while it says so locks again at once (systemd restarts the shell when it fails); a
// fresh boot doesn't. The password is never logged or kept: it goes straight to PAM and is
// dropped. Test sessions (KIRI_DEV_TEST=1, never the installed one) may name another PAM
// folder and service (KIRI_PAM_DIR, KIRI_PAM_SERVICE), so tests never need the user's password.
Singleton {
    id: root

    /// Whether the screen is locked, or about to be.
    readonly property bool locked: root.wanted
    /// Whether a password is being checked.
    readonly property bool checking: pam.active
    /// Whether PAM waits for an answer to a question it asked after the password (such as a
    /// one-time code); the question is `problem`, and unlock() answers it.
    readonly property bool asking: pam.active && pam.responseRequired && root.pending === ""
    /// What to tell the user below the password: a wrong password, a PAM message, or "".
    readonly property string problem: root.problemText
    /// Whether labwc has confirmed every screen shows the lock (set by the lock screen).
    readonly property bool secure: root.secureNow

    /// Internal: the state behind `locked`.
    property bool wanted: false
    /// Internal: the state behind `problem`.
    property string problemText: ""
    /// Internal: the state behind `secure`.
    property bool secureNow: false
    /// Internal: the password typed, held only until PAM asks for it.
    property string pending: ""
    /// Internal: whether to suspend once the lock is secure (sleep()).
    property bool sleepWhenSecure: false
    /// Internal: this boot's ID, or "" until read (or if it can't be).
    property string bootId: ""
    /// Internal: whether the boot ID has been read, or failed to be.
    property bool bootRead: false
    /// Internal: true in a test session, where the PAM folder and service may be overridden.
    readonly property bool testSession: Quickshell.env("KIRI_DEV_TEST") === "1" && !Session.realSession

    /// Locks the screen. Popups close and an armed Restart or Shut down lets go first.
    function lock(): void {
        if (root.wanted)
            return;
        console.info(Log.lock, "locking");
        Popups.close();
        Session.disarm();
        root.problemText = "";
        root.wanted = true;
        ShellState.setLocked(true, root.bootId);
    }

    /// Locks the screen, then suspends once the lock shows on every screen, so the screen is
    /// never seen unlocked on waking.
    function sleep(): void {
        if (!Session.canSuspend)
            return;
        root.sleepWhenSecure = true;
        root.lock();
        if (root.secureNow)
            root.suspendNow();
    }

    /// Checks `password` and unlocks if it's right. While PAM asks a later question (`asking`),
    /// `password` answers that instead.
    function unlock(password: string): void {
        if (!root.wanted)
            return;
        root.problemText = "";
        if (pam.active) {
            if (root.asking)
                pam.respond(password);
            return;
        }
        root.pending = password;
        if (!pam.start()) {
            root.pending = "";
            root.problemText = qsTr("Couldn't check the password");
            console.warn(Log.lock, "PAM didn't start (service " + pam.config + " in " + pam.configDirectory + ")");
        }
    }

    /// Stops a password check that's still running or waiting for an answer.
    function cancel(): void {
        if (!pam.active)
            return;
        console.info(Log.lock, "password check cancelled");
        pam.abort();
        root.pending = "";
        root.problemText = "";
    }

    /// Called by the lock screen when labwc confirms (or stops confirming) that every
    /// screen shows the lock.
    function reportSecure(on: bool): void {
        root.secureNow = on;
        if (on && root.sleepWhenSecure)
            root.suspendNow();
    }

    /// Called when labwc refused or ended the lock without an unlock (such as another locker
    /// holding it), as the lock screen sees it, or when labwc never confirms the lock: the
    /// screen isn't locked, so the state says so too.
    function reportLost(): void {
        if (!root.wanted)
            return;
        console.error(Log.lock, "labwc refused or ended the lock; the screen is not locked");
        root.wanted = false;
        root.secureNow = false;
        root.sleepWhenSecure = false;
        root.cancel();
        ShellState.setLocked(false, "");
        Notifications.post(qsTr("Couldn't lock the screen"), qsTr("Another program may be holding the lock."), "alerts");
    }

    /// Internal: suspends, once.
    function suspendNow(): void {
        root.sleepWhenSecure = false;
        Session.suspend();
    }

    /// Internal: unlocks after a right password.
    function finishUnlock(): void {
        console.info(Log.lock, "unlocked");
        root.wanted = false;
        root.secureNow = false;
        root.sleepWhenSecure = false;
        root.problemText = "";
        ShellState.setLocked(false, "");
    }

    /// Internal: locks again if the state file says the screen was locked in this boot when
    /// the shell stopped. A file without a boot, or a boot that can't be read, locks again.
    function relockIfNeeded(): void {
        if (!ShellState.loaded || !root.bootRead || !ShellState.locked || root.wanted)
            return;
        if (ShellState.lockedBoot !== "" && root.bootId !== "" && ShellState.lockedBoot !== root.bootId) {
            console.info(Log.lock, "the screen was locked in an earlier boot: not locking again");
            ShellState.setLocked(false, "");
            return;
        }
        console.info(Log.lock, "the shell restarted while locked: locking again");
        root.lock();
    }

    Connections {
        function onLoadedChanged() {
            root.relockIfNeeded();
        }

        target: ShellState
    }

    // labwc doesn't answer a lock it won't grant while another locker holds one (labwc
    // 0.20.3, seen headless): no refusal arrives, only no confirmation. Runs only while a
    // lock waits for it.
    Timer {
        interval: Tokens.lockConfirmTimeout
        running: root.wanted && !root.secureNow
        onTriggered: root.reportLost()
    }

    FileView {
        path: "/proc/sys/kernel/random/boot_id"
        blockLoading: false
        printErrors: false
        onLoaded: {
            root.bootId = text().trim();
            root.bootRead = true;
            root.relockIfNeeded();
        }
        onLoadFailed: error => {
            console.warn(Log.lock, "cannot read the boot ID (" + FileViewError.toString(error) + "); a restarted shell will lock again even after a reboot");
            root.bootRead = true;
            root.relockIfNeeded();
        }
    }

    PamContext {
        id: pam

        config: root.testSession && Quickshell.env("KIRI_PAM_SERVICE") ? Quickshell.env("KIRI_PAM_SERVICE") : "login"
        configDirectory: root.testSession && Quickshell.env("KIRI_PAM_DIR") ? Quickshell.env("KIRI_PAM_DIR") : "/etc/pam.d"
        // The first question is the password prompt, answered with what was typed. Any later
        // question (a second factor) and any error (a lockout notice) is shown as it is.
        onPamMessage: {
            if (pam.responseRequired && root.pending !== "") {
                pam.respond(root.pending);
                root.pending = "";
            } else if (pam.responseRequired || pam.messageIsError) {
                root.problemText = pam.message;
            }
        }
        onCompleted: result => {
            root.pending = "";
            if (result === PamResult.Success) {
                root.finishUnlock();
                return;
            }
            console.info(Log.lock, "unlock refused (" + PamResult.toString(result) + ")");
            if (result === PamResult.MaxTries)
                root.problemText = qsTr("Too many tries. Wait a few minutes, then try again.");
            else if (root.problemText === "")
                root.problemText = qsTr("Wrong password");
        }
        onError: error => {
            root.pending = "";
            root.problemText = qsTr("Couldn't check the password");
            console.warn(Log.lock, "PAM failed: " + PamError.toString(error));
        }
    }
}
