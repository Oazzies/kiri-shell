pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// LockScreen: the lock, through the ext-session-lock protocol. While services/Lock.qml says
// locked, labwc shows only these surfaces, one per screen (LockSurface), and sends them all
// keys and clicks; nothing else, the bar and fullscreen windows included, can be seen. labwc
// confirms once every screen shows its surface ("secure"); the lock service waits for that
// before suspending. If the shell dies while locked, labwc keeps every screen blank and
// locked until a new shell locks again (the lock service does, from the state file).
// A reload (the shell's files changing) makes every object again, the lock service too,
// which starts unlocked. WlSessionLock hands its lock to its new self, but unlocks if the new
// one doesn't say locked at that moment (Quickshell 0.3.2), so "locked" is kept across the
// reload in PersistentProperties, declared first so it's restored first. If labwc refuses
// the lock (another locker holds it) or ends it without an unlock, the lock service is told,
// so the shell never believes a screen is locked that isn't. Only the main screen's surface
// shows the clock, the password and the chips; the others show the wallpaper and pass their
// keys to it (KeyRelay).
Scope {
    id: root

    // Reports a lock the lock service wants but labwc doesn't hold.
    function checkHeld(): void {
        if (Lock.locked && !lock.locked)
            Lock.reportLost();
    }

    PersistentProperties {
        id: memory

        /// Whether the screen was locked before the reload.
        property bool locked: false

        reloadableId: "kiriLockScreen"
        onReloaded: {
            if (!memory.locked)
                return;
            console.info(Log.lock, "reloaded while locked: keeping the lock");
            Lock.lock();
        }
    }

    Connections {
        function onLockedChanged() {
            memory.locked = Lock.locked;
            // After the session lock has had its turn to act on the change.
            if (Lock.locked)
                Qt.callLater(root.checkHeld);
        }

        target: Lock
    }

    KeyRelay {
        id: keyRelay
    }

    WlSessionLock {
        id: lock

        reloadableId: "kiriSessionLock"
        locked: Lock.locked || memory.locked
        onSecureChanged: Lock.reportSecure(lock.secure)
        onLockedChanged: root.checkHeld()

        LockSurface {
            relay: keyRelay
        }
    }
}
