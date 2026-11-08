import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// PopupsIpc: lets labwc's keybinds (labwc/rc.xml.in) reach the popups. Super+Escape runs
// `qs ipc call popups close`: an open popup holds the keyboard, and the compositor's own
// keybinds still work while it does, so this is the way out if a popup ever failed to close
// itself. Super+V runs `qs ipc call popups clipboard`.
IpcHandler {
    id: root

    /// Closes the open popup, if any.
    function close(): void {
        Popups.close();
    }

    /// Opens or closes the clipboard history on the screen with the focused window, at its
    /// right end, under the bar's status icons.
    function clipboard(): void {
        const name = Windows.active?.screens[0]?.name;
        const screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        if (screen)
            Popups.toggle("clipboard", screen, screen.width);
    }

    target: "popups"
}
