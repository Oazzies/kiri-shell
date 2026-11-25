pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland

// Windows: the open windows, as labwc reports them over the foreign-toplevel protocol
// (Quickshell's ToplevelManager). The dock and the bar ask it to bring up, minimise or close
// windows, and it owns "show desktop": minimise everything, then bring back exactly those
// windows on the second click. Everything here follows compositor events; nothing polls.
Singleton {
    id: root

    /// Every open window, in the order the compositor announced them (oldest first).
    readonly property list<Toplevel> toplevels: ToplevelManager.toplevels.values
    /// The focused window, or null when none is focused.
    readonly property Toplevel active: ToplevelManager.activeToplevel
    /// True after showDesktop() minimised windows, until they're restored, another window is
    /// brought up, or every one of them has closed.
    readonly property bool desktopShown: root.hidden.some(t => t !== null && root.toplevels.includes(t))

    /// Windows minimised by showDesktop(), to restore on the next call.
    property list<Toplevel> hidden: []
    /// The window that was focused when the desktop was shown; it's brought up last.
    property Toplevel focusedBeforeDesktop: null

    // Windows coming and going, at debug level, to trace an app that runs without a window
    // (a single-instance app whose window vanished swallows every later launch). The app ID
    // only: titles can name private documents.
    Connections {
        function onObjectInsertedPost(object: QtObject, index: int) {
            console.debug(Log.windows, "window opened: " + ((object as Toplevel)?.appId ?? ""));
        }

        function onObjectRemovedPost(object: QtObject, index: int) {
            console.debug(Log.windows, "window closed: " + ((object as Toplevel)?.appId ?? ""));
        }

        target: ToplevelManager.toplevels
    }

    /// Brings a window to the front and focuses it, un-minimising it if needed.
    function activate(toplevel: Toplevel) {
        if (!toplevel)
            return;
        // labwc 0.20.3 focuses a minimised window on activate but leaves it minimised, so it
        // would stay hidden; un-minimise it first (found by scripts/test-ui).
        if (toplevel.minimized)
            toplevel.minimized = false;
        toplevel.activate();
    }

    /// True while a fullscreen window shows on any screen: minimised ones don't count.
    readonly property bool anyFullscreen: root.toplevels.some(t => t.fullscreen && !t.minimized)

    /// Returns true while a fullscreen window shows on `screen`, such as a game: minimised
    /// ones don't count. Used in bindings, which update as windows enter and leave fullscreen.
    function hasFullscreen(screen: ShellScreen): bool {
        if (!screen)
            return false;
        // Matched by name: a toplevel's screen list and Quickshell.screens aren't documented
        // to share objects.
        return root.toplevels.some(t => t.fullscreen && !t.minimized && Array.from(t.screens).some(s => s?.name === screen.name));
    }

    /// Minimises a window.
    function minimize(toplevel: Toplevel) {
        if (toplevel)
            toplevel.minimized = true;
    }

    /// Asks a window to close; the app may still ask to save first.
    function close(toplevel: Toplevel) {
        if (toplevel)
            toplevel.close();
    }

    /// Minimises every window, or restores the ones it minimised if the desktop is shown.
    function toggleDesktop() {
        if (root.desktopShown) {
            const restore = root.hidden.filter(t => t !== null && root.toplevels.includes(t));
            const focused = root.focusedBeforeDesktop;
            root.hidden = [];
            root.focusedBeforeDesktop = null;
            for (const t of restore)
                t.minimized = false;
            if (focused && restore.includes(focused))
                focused.activate();
            console.info(Log.windows, "show desktop: restored " + restore.length + " window(s)");
            return;
        }
        const focused = root.active;
        // The focused window goes last. Minimising it earlier makes labwc focus another
        // window that's still visible, and that activation would end "desktop shown"
        // (onActiveChanged) before the rest are minimised.
        const visible = root.toplevels.filter(t => !t.minimized && t !== focused);
        if (focused && !focused.minimized)
            visible.push(focused);
        root.focusedBeforeDesktop = focused;
        root.hidden = visible;
        for (const t of visible)
            t.minimized = true;
        console.info(Log.windows, "show desktop: minimised " + visible.length + " window(s)");
    }

    // Bringing any window up (by click, Alt+Tab or a new window) ends "desktop shown", so the
    // next click minimises again instead of restoring a stale set.
    onActiveChanged: {
        if (root.desktopShown && root.active && !root.active.minimized) {
            root.hidden = [];
            root.focusedBeforeDesktop = null;
        }
    }
}
