import QtQuick
import Quickshell.Wayland
import qs.services

// LockScreen: the lock, through the ext-session-lock protocol. While services/Lock.qml says
// locked, labwc shows only these surfaces, one per screen (LockSurface), and sends them all
// keys and clicks; nothing else, the bar and fullscreen windows included, can be seen. labwc
// confirms once every screen shows its surface ("secure"); the lock service waits for that
// before suspending. If the shell dies while locked, labwc keeps every screen blank and
// locked until a new shell locks again (the lock service does, from the state file).
WlSessionLock {
    id: root

    locked: Lock.locked
    onSecureChanged: Lock.reportSecure(root.secure)

    LockSurface {}
}
