pragma ComponentBehavior: Bound

import QtQuick
import "ClockRoll.js" as ClockRoll
import qs.services
import qs.theme

// DesktopClock: the big clock and the date line under it, as design/Main.dc.html draws
// them: Montserrat ExtraBold time ("15.12") and a Montserrat Bold uppercase date, centred
// on one line with the sun. On the minute, the characters that change roll up
// (RollingChar). Each character is placed where it sits in the whole kerned string
// (ClockRoll.js), so the clock reads as one line of text. The owner of this item gives it
// the layout's numbers for its screen. Nothing runs between minutes.
Item {
    id: root

    /// The x of the centre line the clock and date are centred on.
    property real centreX
    /// The top of the clock's text block.
    property real clockTop
    /// The clock's font size in pixels.
    property real clockSize
    /// The date line's font size in pixels.
    property real dateSize
    /// The gap between the clock's text block and the date line.
    property real dateGap
    /// Whether the minute's change rolls. The desktop turns it off while a fullscreen window
    /// covers the screen, where a roll would be work nobody sees.
    property bool animate: true

    /// Puts every character in its place for the current time, rolling the changed ones if
    /// `animate`.
    function place(animate: bool) {
        const text = Time.desktopTime;
        const offsets = ClockRoll.offsets(text, s => metrics.advanceWidth(s));
        const left = root.centreX - metrics.advanceWidth(text) / 2;
        for (let i = 0; i < chars.count; i++)
            (chars.itemAt(i) as RollingChar)?.show(text[i] ?? "", left + (offsets[i] ?? 0), animate);
    }

    /// Re-places the characters without rolling once the current changes have settled: the
    /// font metrics follow clockSize through a binding, which may update after this item's
    /// own handlers run.
    function relayout() {
        relayoutLater.restart();
    }

    onCentreXChanged: root.relayout()
    Component.onCompleted: Fonts.checkDisplay()
    onClockSizeChanged: root.relayout()

    Connections {
        function onDesktopTimeChanged() {
            root.place(root.animate);
        }

        target: Time
    }

    // One turn of the event loop later, as Qt.callLater would, but owned by this item: a
    // clock removed just after it was made (the main screen moving at start-up) takes its
    // pending re-layout with it, where a Qt.callLater would still run on its destroyed
    // characters and make Qt warn "attempted to evaluate a function in an invalid context".
    Timer {
        id: relayoutLater

        interval: 0
        onTriggered: root.place(false)
    }

    FontMetrics {
        id: metrics

        font.family: Tokens.fontDisplay
        font.weight: Tokens.fontWeightDisplay
        // Qt warns on a pixel size of 0, which the size is until the layout exists.
        font.pixelSize: Math.max(1, root.clockSize)
        font.letterSpacing: root.clockSize * Tokens.trackingDisplay
    }

    // The design sets line-height: 1, so the clock's text block is one font size tall. A
    // roll moves characters out of it and into it, so it clips (as the design's example
    // does with overflow: hidden).
    Item {
        id: clockBlock

        y: root.clockTop
        width: root.width
        height: root.clockSize
        clip: true

        Repeater {
            id: chars

            model: Time.desktopTime.length

            delegate: RollingChar {
                font: metrics.font
                lineHeight: root.clockSize
            }

            onItemAdded: root.relayout()
        }
    }

    Text {
        x: root.centreX - width / 2
        y: clockBlock.y + clockBlock.height + root.dateGap
        text: Time.dateLine
        color: Tokens.clockBlack
        font.family: Tokens.fontDisplay
        font.weight: Tokens.fontWeightHeading
        font.pixelSize: Math.max(1, root.dateSize)
        font.letterSpacing: root.dateSize * Tokens.trackingDateLine
        font.capitalization: Font.AllUppercase
    }
}
