pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.theme

// Desktop: the wallpaper of one screen, as design/Main.dc.html draws it: a flat colour with
// the sun and the big clock, behind every window. It's a layer-shell surface on the background layer that
// spans the whole screen, under the bar and dock too (it reserves no space). A right-click
// opens the desktop's menu at the pointer, a Kiri menu like the dock's (Phase 11a); other
// clicks do nothing. It takes the clicks itself, so labwc's own desktop menu (Terminal,
// Reconfigure, Exit) never opens while the shell runs; it's still there if the shell is down.
// It never takes the keyboard; the menu does while it's open. The sun and clock are
// DesktopScene, shared with the lock screen, and show on the main screen only
// (services/Screens.qml); the others are a plain wallpaper.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this desktop belongs to, supplied by Variants over Screens.list.
    required property ShellScreen modelData
    /// The screen's name, kept for the removal log line: when a monitor goes away, modelData
    /// is already null by the time this window is destroyed.
    property string screenName
    /// Whether the clock's digits roll on the minute: not while a fullscreen window, such as
    /// a game, covers this screen, where a roll would be GPU work nobody sees.
    readonly property bool rolls: !Windows.hasFullscreen(root.modelData)
    /// Whether this is the main screen, which has the sun and clock.
    readonly property bool main: Screens.isMain(root.modelData)
    screen: root.modelData
    color: Tokens.wallpaper
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // Lets labwc window rules and screenshots identify the desktop's surfaces.
    WlrLayershell.namespace: "kiri-desktop"
    Component.onCompleted: {
        root.screenName = root.modelData.name;
        console.info(Log.desktop, "desktop created on " + root.screenName);
    }
    // Debug level: a fullscreen game toggles it often, and scripts/test-ui turns it on to see
    // the pause. The property's first value arrives before Component.onCompleted names the
    // screen, and isn't a change worth logging; nor is one on a screen without the clock.
    onRollsChanged: {
        if (root.screenName !== "" && root.main)
            console.debug(Log.desktop, (root.rolls ? "clock roll resumed on " : "clock roll paused on ") + root.screenName);
    }
    Component.onDestruction: console.info(Log.desktop, "desktop removed from " + root.screenName)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Made only on the main screen: elsewhere there's nothing to draw but the colour.
    Loader {
        anchors.fill: parent
        active: root.main

        sourceComponent: DesktopScene {
            animate: root.rolls
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: mouse => menu.open(area, mouse.x, mouse.y)
    }

    Menu {
        id: menu
        // A right-click elsewhere on the desktop moves the menu there, not just closes it.
        toggles: false

        items: [
            {
                "text": qsTr("Open terminal"),
                "run": () => Apps.openTerminal()
            },
            {
                "text": qsTr("Arrange displays"),
                "run": () => DisplayLayout.arrange()
            },
            {
                "text": qsTr("Settings"),
                "run": () => Settings.open("")
            },
            {
                "separator": true
            },
            {
                "text": Windows.desktopShown ? qsTr("Restore windows") : qsTr("Show desktop"),
                "run": () => Windows.toggleDesktop()
            }
        ]
        onTriggered: index => menu.items[index].run()
    }
}
