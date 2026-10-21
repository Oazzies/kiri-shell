import QtQuick
import Quickshell.Io
import qs.services

// ShowDesktopIpc: takes "show the desktop" requests from outside the shell. labwc runs
// `qs ipc call desktop toggle` for Super+D (labwc/rc.xml.in), so the key and the bar's
// button share one state in the windows service. labwc's own ToggleShowDesktop kept a
// separate state, so a press of one couldn't be undone by the other.
IpcHandler {
    id: root

    /// Minimises every window, or brings back the ones it minimised. Bound to Super+D.
    function toggle(): void {
        Windows.toggleDesktop();
    }

    target: "desktop"
}
