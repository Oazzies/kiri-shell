import QtQuick
import "DesktopLayout.js" as DesktopLayout
import qs.services
import qs.theme

// DesktopScene: the sun and the big clock with its date, as design/Main.dc.html draws them,
// with the design's 1920×1080 frame scaled to fit this item (DesktopLayout.js). The desktop
// (Desktop.qml) and the lock screen (lock/LockSurface.qml) both draw it over the wallpaper
// colour, so locking looks like the desktop with the windows gone.
Item {
    id: root

    /// Whether the clock's digits roll on the minute.
    property bool animate: true
    /// Where the sun and clock go, scaled to this item, or null before it has a size; the lock
    /// screen places its own parts with its `scale`.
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
        animate: root.animate
    }
}
