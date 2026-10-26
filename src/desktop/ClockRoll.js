.pragma library

// ClockRoll: the arithmetic behind the big clock's digit roll (design/Motion.dc.html, "Clock
// minute"). Each character is drawn on its own so a changed one can roll, but placed where
// it sits in the whole kerned string, so the clock looks exactly like one line of text
// (Montserrat kerns pairs such as "7." by up to 15 px at 224 px). Pure JS, so qmltestrunner
// can test it; the caller passes the font's advance-width function.

/**
 * Returns the x of each character of `text` within the kerned string: the advance of the
 * text up to and including that character, minus the character's own advance, so the kern
 * between it and the character before is included. `advance(s)` returns the advance width
 * of string s in the clock's font.
 */
function offsets(text, advance) {
    const xs = [];
    for (let i = 0; i < text.length; i++)
        xs.push(advance(text.slice(0, i + 1)) - advance(text[i]));
    return xs;
}

/** Returns, for each position of `next`, whether its character differs from `previous`. */
function changed(previous, next) {
    const flags = [];
    for (let i = 0; i < next.length; i++)
        flags.push(previous[i] !== next[i]);
    return flags;
}
