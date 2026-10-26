import QtQuick
import qs.services
import qs.theme

// DesktopClock: the big clock and the date line under it, as design/Main.dc.html draws
// them: Montserrat ExtraBold time ("15.12") and a Montserrat Bold uppercase date, centred
// on one line with the sun. The owner of this item gives it the layout's numbers for its
// screen. It changes on the minute (the Time service) and does nothing in between.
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

    // The design sets line-height: 1, so the clock's text block is one font size tall, with
    // the glyphs centred in it the way CSS centres them. Qt applies a fixed line height only
    // to multi-line text, so the block is an Item and the text is centred inside it.
    Item {
        id: clockBlock

        x: root.centreX - clock.width / 2
        y: root.clockTop
        width: clock.width
        height: root.clockSize

        Text {
            id: clock

            anchors.verticalCenter: parent.verticalCenter
            text: Time.desktopTime
            color: Tokens.clockBlack
            font.family: Tokens.fontDisplay
            font.weight: Tokens.fontWeightDisplay
            font.pixelSize: root.clockSize
            font.letterSpacing: root.clockSize * Tokens.trackingDisplay
            // Curve rendering draws the glyphs as vectors: sharp at 300 px, without a large
            // glyph texture.
            renderType: Text.CurveRendering
            Component.onCompleted: {
                if (clock.fontInfo.family !== Tokens.fontDisplay)
                    console.warn(Log.desktop, "font " + Tokens.fontDisplay + " isn't installed; the clock uses " + clock.fontInfo.family);
            }
        }
    }

    Text {
        x: root.centreX - width / 2
        y: clockBlock.y + clockBlock.height + root.dateGap
        text: Time.dateLine
        color: Tokens.clockBlack
        font.family: Tokens.fontDisplay
        font.weight: Tokens.fontWeightHeading
        font.pixelSize: root.dateSize
        font.letterSpacing: root.dateSize * Tokens.trackingDateLine
        font.capitalization: Font.AllUppercase
    }
}
