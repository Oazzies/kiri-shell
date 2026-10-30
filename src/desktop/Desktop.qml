import QtQuick
import Quickshell
import Quickshell.Wayland
import "DesktopLayout.js" as DesktopLayout
import qs.services
import qs.theme

// Desktop: the wallpaper of one screen, as design/Main.dc.html draws it: a flat colour with
// the sun and the big clock, behind every window. It's a layer-shell surface on the background layer that
// spans the whole screen, under the bar and dock too (it reserves no space). It takes no
// input at all: clicks pass through to labwc, whose desktop menu opens on a right-click, and
// it never takes the keyboard. The design's 1920×1080 frame is scaled to fit the screen
// (DesktopLayout.js).
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this desktop belongs to, supplied by Variants over Quickshell.screens.
    required property ShellScreen modelData
    /// The screen's name, kept for the removal log line: when a monitor goes away, modelData
    /// is already null by the time this window is destroyed.
    property string screenName
    /// Whether the clock's digits roll on the minute: not while a fullscreen window, such as
    /// a game, covers this screen, where a roll would be GPU work nobody sees.
    readonly property bool rolls: !Windows.hasFullscreen(root.modelData)
    /// Where the sun and clock go on this screen, or null before the window has a size.
    readonly property var layout: DesktopLayout.layout(root.width, root.height, {
        "frameWidth": Tokens.desktopFrameWidth,
        "frameHeight": Tokens.desktopFrameHeight,
        "sunX": Tokens.sunX,
        "sunY": Tokens.sunY,
        "sunSize": Tokens.sunSize,
        "clockTop": Tokens.desktopClockTop,
        "centreOffset": Tokens.desktopCentreOffset,
        "dateGap": Tokens.desktopDateGap,
        "clockSize": Tokens.fontSizeDesktopClock,
        "dateSize": Tokens.fontSizeDateLine
    })

    screen: root.modelData
    color: Tokens.wallpaper
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // Lets labwc window rules and screenshots identify the desktop's surfaces.
    WlrLayershell.namespace: "greige-desktop"
    Component.onCompleted: {
        root.screenName = root.modelData.name;
        console.info(Log.desktop, "desktop created on " + root.screenName);
    }
    // Debug level: a fullscreen game toggles it often, and scripts/test-ui turns it on to see
    // the pause. The property's first value arrives before Component.onCompleted names the
    // screen, and isn't a change worth logging.
    onRollsChanged: {
        if (root.screenName !== "")
            console.debug(Log.desktop, (root.rolls ? "clock roll resumed on " : "clock roll paused on ") + root.screenName);
    }
    Component.onDestruction: console.info(Log.desktop, "desktop removed from " + root.screenName)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // An empty input region: every click goes through to the compositor.
    mask: Region {}

    Rectangle {
        visible: Config.sunVisible && root.layout !== null
        x: root.layout?.sunX ?? 0
        y: root.layout?.sunY ?? 0
        width: root.layout?.sunSize ?? 0
        height: root.layout?.sunSize ?? 0
        radius: (root.layout?.sunSize ?? 0) / 2
        color: Config.sunColor !== "" ? Config.sunColor : Tokens.sunRed
    }

    DesktopClock {
        visible: root.layout !== null
        anchors.fill: parent
        centreX: root.layout?.centreX ?? 0
        clockTop: root.layout?.clockTop ?? 0
        clockSize: root.layout?.clockSize ?? 0
        dateSize: root.layout?.dateSize ?? 0
        dateGap: root.layout?.dateGap ?? 0
        animate: root.rolls
    }
}
