import QtQuick
import Quickshell.Io
import qs.services

// PopupsIpc: lets labwc close the open popup. Super+Escape runs `qs ipc call popups close`
// (labwc/rc.xml.in). An open popup holds the keyboard, and the compositor's own keybinds
// still work while it does, so this is the way out if a popup ever failed to close itself.
IpcHandler {
    id: root

    /// Closes the open popup, if any.
    function close(): void {
        Popups.close();
    }

    target: "popups"
}
