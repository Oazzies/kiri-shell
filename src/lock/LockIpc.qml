import Quickshell.Io
import qs.services

// LockIpc: `qs ipc call lock lock` locks the screen. labwc's Super+L runs it
// (labwc/rc.xml.in), and so can a script or a suspend hook.
IpcHandler {
    target: "lock"

    /// Locks the screen.
    function lock(): void {
        Lock.lock();
    }
}
