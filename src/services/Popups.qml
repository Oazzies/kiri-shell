pragma Singleton

import QtQuick
import Quickshell

// Popups: which bar popup is open, on which screen, and under which point of the bar. Only
// one is open at a time. Bar buttons ask for one with toggle(); the popup surfaces
// (components/PopupSurface.qml) show what this says. While a popup is open it holds the
// keyboard, so every way of closing it comes through here: Escape, a click outside, another
// popup, labwc's Super+Escape (`qs ipc call popups close`), a fullscreen window appearing on
// its screen, or its screen going away.
Singleton {
    id: root

    /// The open popup's name, such as "calendar", or "" when none is open.
    readonly property string current: root.openName
    /// A popup playing its closing animation, or "". Its surface stays loaded until then.
    readonly property string leaving: root.leavingName
    /// The screen the open popup is on, or null.
    readonly property ShellScreen screen: Screens.byName(root.openScreenName)
    /// Where on that screen the popup centres, in logical pixels from its left edge: the
    /// middle of the bar button that opened it.
    readonly property real anchorX: root.openAnchorX

    // The service's own state, kept separately so the public properties above stay
    // read-only. QML has no private properties; only this file writes these.
    /// Internal: the state behind `current`.
    property string openName: ""
    /// Internal: the state behind `leaving`.
    property string leavingName: ""
    // By name rather than the ShellScreen itself: a removed monitor's object is destroyed
    // while the screen list changes, and a binding holding it would see both at once (a
    // binding loop, seen in scripts/test-ui's hot-plug check).
    /// Internal: the name of the screen behind `screen`.
    property string openScreenName: ""
    /// Internal: the state behind `anchorX`.
    property real openAnchorX: 0

    // Fullscreen windows, such as games, that aren't minimised. One more, on any screen,
    // closes the popup: nothing the shell draws may cover one, and the popup holds the
    // keyboard the game needs.
    readonly property int fullscreenCount: Windows.toplevels.filter(t => t.fullscreen && !t.minimized).length
    /// Internal: the fullscreen count last seen, to tell a window entering fullscreen from one
    /// leaving it.
    property int seenFullscreenCount: 0
    // The popup's screen still exists; a monitor unplugged while its popup is open closes it.
    readonly property bool screenPresent: root.screen !== null

    /// Returns true while `name`'s surface should exist: open, or playing its closing animation.
    function loaded(name: string): bool {
        return root.openName === name || root.leavingName === name;
    }

    /// Opens popup `name` on `screen`, centred under `anchorX`, or closes it if it's already
    /// open there. Another open popup closes first.
    function toggle(name: string, screen: ShellScreen, anchorX: real): void {
        if (root.openName === name && root.openScreenName === screen?.name) {
            root.close();
            return;
        }
        root.open(name, screen, anchorX);
    }

    /// Opens popup `name` on `screen`, centred under `anchorX`. Another open popup closes first.
    function open(name: string, screen: ShellScreen, anchorX: real): void {
        if (!screen) {
            console.warn(Log.popups, "can't open " + name + " without a screen");
            return;
        }
        if (Windows.hasFullscreen(screen)) {
            console.info(Log.popups, name + " not opened: a fullscreen window is on " + screen.name);
            return;
        }
        if (root.openName !== "" && root.openName !== name)
            root.leavingName = root.openName;
        else if (root.leavingName === name)
            root.leavingName = "";
        Menus.closeAll();
        root.openScreenName = screen.name;
        root.openAnchorX = anchorX;
        root.openName = name;
        console.info(Log.popups, name + " opened on " + screen.name);
    }

    /// Closes the open popup, if any. It plays its closing animation, then unloads.
    function close(): void {
        if (root.openName === "")
            return;
        console.info(Log.popups, root.openName + " closed");
        root.leavingName = root.openName;
        root.openName = "";
    }

    /// Called by a popup surface when its closing animation has finished.
    function finishedLeaving(name: string): void {
        if (root.leavingName === name)
            root.leavingName = "";
    }

    onFullscreenCountChanged: {
        if (root.fullscreenCount > root.seenFullscreenCount) {
            root.close();
            // A menu too: the desktop's sits on a surface that stays under the window and
            // would keep the keyboard.
            Menus.closeAll();
        }
        root.seenFullscreenCount = root.fullscreenCount;
    }
    onScreenPresentChanged: {
        if (!root.screenPresent && root.openName !== "") {
            console.info(Log.popups, root.openName + " closed: its screen was removed");
            // No surface is left to finish an animation on a removed screen. The screen's name
            // stays: clearing it here, inside the change it drives, is a binding loop, and
            // with nothing open it's never used.
            root.openName = "";
            root.leavingName = "";
        }
    }
}
