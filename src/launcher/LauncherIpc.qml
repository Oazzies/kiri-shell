import QtQuick
import Quickshell.Io
import qs.services

// LauncherIpc: takes "open the launcher" requests from outside the shell. labwc runs
// `qs ipc call launcher toggle` when the Super key is tapped (labwc/rc.xml.in), and
// QS_CONFIG_PATH tells `qs` which shell instance to call.
IpcHandler {
    id: root

    /// Opens the launcher, or closes it when it's open. Bound to a tap of the Super key.
    function toggle(): void {
        Launcher.toggle();
    }

    target: "launcher"
}
