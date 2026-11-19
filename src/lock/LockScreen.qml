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
// reload in PersistentProperties, declared first so it's restored first.
Scope {
    id: root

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
        }

        target: Lock
    }

    WlSessionLock {
        id: lock

        reloadableId: "kiriSessionLock"
        locked: Lock.locked || memory.locked
        onSecureChanged: Lock.reportSecure(lock.secure)

        LockSurface {}
    }
}
