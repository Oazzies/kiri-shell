.pragma library

// DesktopLayout: where the sun, the big clock and the date line go on a screen of any size.
// The design draws them in a 1920×1080 frame. The rule (chosen by the owner in Phase 3) is
// to scale that frame to the largest size that fits the screen, keep its proportions and
// centre it, so a 16:9 screen shows exactly the design, enlarged, and other shapes get
// wallpaper around it. Pure JS, so qmltestrunner can test it; the design numbers come in
// from Tokens through the caller.

/**
 * Returns the desktop's layout on a width × height screen (logical pixels), or null if the
 * size isn't positive. `design` holds the frame's numbers, from Tokens:
 * { frameWidth, frameHeight, sunX, sunY, sunSize, clockTop, centreOffset, dateGap,
 *   clockSize, dateSize }.
 * The result: { scale, centreX, sunX, sunY, sunSize, clockTop, clockSize, dateGap, dateSize },
 * all in screen pixels. centreX is the shared centre line of the sun and the clock.
 */
function layout(width, height, design) {
    if (!(width > 0) || !(height > 0))
        return null;
    const scale = Math.min(width / design.frameWidth, height / design.frameHeight);
    const originX = (width - design.frameWidth * scale) / 2;
    const originY = (height - design.frameHeight * scale) / 2;
    return {
        "scale": scale,
        "centreX": originX + (design.frameWidth / 2 + design.centreOffset) * scale,
        "sunX": originX + design.sunX * scale,
        "sunY": originY + design.sunY * scale,
        "sunSize": design.sunSize * scale,
        "clockTop": originY + design.clockTop * scale,
        "clockSize": design.clockSize * scale,
        "dateGap": design.dateGap * scale,
        "dateSize": design.dateSize * scale
    };
}
