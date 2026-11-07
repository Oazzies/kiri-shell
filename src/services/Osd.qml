pragma Singleton

import QtQuick
import Quickshell
import qs.theme

// Osd: when and where the volume pill (popups/VolumeOsd.qml) shows. It shows for a moment
// whenever the output volume or mute changes, whoever changed it: the volume keys (labwc
// runs wpctl), a scroll on the bar, another app. Not while quick settings is open, whose
// slider already shows the level, and not on a screen with a fullscreen window. It picks the
// screen with the focused window when it appears and stays there, unless that screen is
// unplugged: then it's gone at once (no window left to fade) and the next change picks again.
Singleton {
    id: root

    /// True while the pill shows, from a change until its time runs out.
    readonly property bool shown: root.isShown
    /// True while the pill fades out; its window stays until finishedLeaving().
    readonly property bool leaving: root.isLeaving
    /// The screen the pill shows on, or null once that screen is gone.
    readonly property ShellScreen screen: Quickshell.screens.find(s => s.name === root.screenName) ?? null

    // QML has no private properties; only this file writes these.
    /// Internal: the state behind `shown`.
    property bool isShown: false
    /// Internal: the state behind `leaving`.
    property bool isLeaving: false
    /// Internal: the name of the screen behind `screen`, kept by name so an unplugged
    /// screen's destroyed object is never held.
    property string screenName: ""

    /// Shows the pill, or keeps it up for another while.
    function show(): void {
        if (Popups.current === "quicksettings")
            return;
        const name = Windows.active?.screens[0]?.name;
        const screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0] ?? null;
        if (!screen || Windows.hasFullscreen(screen))
            return;
        if ((!root.isShown && !root.isLeaving) || root.screen === null)
            root.screenName = screen.name;
        root.isShown = true;
        root.isLeaving = false;
        hide.restart();
    }

    /// Called by the pill when it has faded out.
    function finishedLeaving(): void {
        if (!root.isShown)
            root.isLeaving = false;
    }

    Connections {
        function onLevelChanged() {
            root.show();
        }

        target: Audio
    }

    Timer {
        id: hide

        interval: Tokens.osdDuration
        onTriggered: {
            root.isLeaving = root.screen !== null;
            root.isShown = false;
        }
    }

    // The pill's window went with its screen, so no fade will report its end.
    onScreenChanged: {
        if (root.screen === null)
            root.isLeaving = false;
    }
}
