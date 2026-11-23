pragma Singleton

import QtQuick
import Quickshell

// Screens: the outputs the shell draws on. When the last output goes away (every monitor
// unplugged or switched off), Qt keeps one placeholder screen with no name and no output
// behind it; a bar, dock or desktop made for it can't be placed (Quickshell logs "Layershell
// screen does not correspond to a real screen"), and a popup or toast there has nowhere to
// show. So every per-screen surface and every "which screen" choice uses this list, which
// leaves the placeholder out: with no output, the shell draws nothing until one returns.
Singleton {
    id: root

    /// The real screens, in Quickshell's order; empty while no output is connected.
    readonly property list<ShellScreen> list: Quickshell.screens.filter(s => s.name !== "")

    /// Returns the real screen named `name`, or null.
    function byName(name: string): ShellScreen {
        return name === "" ? null : root.list.find(s => s.name === name) ?? null;
    }

    /// Returns the screen of the focused window, else the first screen, else null (no output).
    function focused(): ShellScreen {
        return root.byName(Windows.active?.screens[0]?.name ?? "") ?? root.list[0] ?? null;
    }
}
