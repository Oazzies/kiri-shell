pragma Singleton

import QtQuick
import Quickshell
import "ScreenModel.js" as ScreenModel

// Screens: the outputs the shell draws on. When the last output goes away (every monitor
// unplugged or switched off), Qt keeps one placeholder screen with no name and no output
// behind it; a bar, dock or desktop made for it can't be placed (Quickshell logs "Layershell
// screen does not correspond to a real screen"), and a popup or toast there has nowhere to
// show. So every per-screen surface and every "which screen" choice uses this list, which
// leaves the placeholder out: with no output, the shell draws nothing until one returns.
//
// One of them is the main screen (Phase 9): the only one with the bar, dock, clock and sun,
// the popups, launcher, OSD and toasts, and the lock screen's form. The others show only the
// wallpaper, as more room for windows. It's the screen the config names (screens.main), or
// the leftmost; when it's unplugged, the leftmost left takes over until it's back.
Singleton {
    id: root

    /// The real screens, in Quickshell's order; empty while no output is connected.
    readonly property list<ShellScreen> list: Quickshell.screens.filter(s => s.name !== "")
    /// The main screen, or null while no output is connected.
    readonly property ShellScreen main: root.list[ScreenModel.mainIndex(root.list.map(s => ({
                    "name": s.name,
                    "model": s.model,
                    "x": s.x,
                    "y": s.y
                })), Config.screensMain)] ?? null
    /// Returns whether `screen` is the main screen.
    function isMain(screen: ShellScreen): bool {
        return screen !== null && root.main !== null && screen.name === root.main.name;
    }

    /// Returns the real screen named `name`, or null.
    function byName(name: string): ShellScreen {
        return name === "" ? null : root.list.find(s => s.name === name) ?? null;
    }

    /// Returns the screen of the focused window, else the first screen, else null (no output).
    function focused(): ShellScreen {
        return root.byName(Windows.active?.screens[0]?.name ?? "") ?? root.list[0] ?? null;
    }

    onMainChanged: console.info(Log.shell, "main screen: " + (root.main?.name ?? "none"))
}
