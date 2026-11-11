import QtQuick
import qs.theme

// RollingChar: one character of the big desktop clock. When it changes, the old character
// moves up and out while the new one comes up from below, and the slot slides to its new
// place in the line, as design/Motion.dc.html ("Clock minute": 400 ms, digits roll up)
// draws it. With reduced motion the characters cross-fade in place and the slot jumps, as
// the design's reduced-motion setting asks (fades only). The clock tells it what to show
// through show(); nothing runs between changes.
Item {
    id: root

    /// The clock's font.
    property font font
    /// Height of the clock's text block; a roll moves the characters by this much.
    property real lineHeight
    /// Where the roll is: 0 when it starts, 1 when the new character is in place.
    property real progress: 1
    /// How far a roll moves the characters: a whole line, or nothing with reduced motion.
    readonly property real travel: Tokens.reducedMotion ? 0 : root.lineHeight

    /// Shows `character` at `targetX`. With `animate`, a changed character rolls in and the
    /// slot slides; without, both change at once.
    function show(character: string, targetX: real, animate: bool) {
        roll.complete();
        if (!animate) {
            root.x = targetX;
            incoming.text = character;
            outgoing.text = "";
            root.progress = 1;
            return;
        }
        const rolls = character !== incoming.text;
        // An unchanged character that stays put has nothing to animate.
        if (!rolls && targetX === root.x)
            return;
        if (rolls) {
            outgoing.text = incoming.text;
            incoming.text = character;
            root.progress = 0;
        }
        slide.from = root.x;
        slide.to = targetX;
        roll.start();
    }

    height: root.lineHeight

    ParallelAnimation {
        id: roll

        NumberAnimation {
            id: slide

            target: root
            property: "x"
            // The slot travels, so with reduced motion it jumps.
            duration: Tokens.reducedMotion ? 0 : Tokens.durationSlow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeMove
        }

        NumberAnimation {
            target: root
            property: "progress"
            to: 1
            duration: Tokens.durationSlow
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeMove
        }
    }

    // Each character is centred in the line-height block the way CSS centres it; the roll
    // moves it a whole block up or down from there.
    Text {
        id: outgoing

        y: (root.lineHeight - height) / 2 - root.progress * root.travel
        visible: root.progress < 1
        opacity: Tokens.reducedMotion ? 1 - root.progress : 1
        color: Tokens.clockBlack
        font: root.font
        // Curve rendering draws the glyphs as vectors: sharp at 300 px, without a large
        // glyph texture.
        renderType: Text.CurveRendering
    }

    Text {
        id: incoming

        y: (root.lineHeight - height) / 2 + (1 - root.progress) * root.travel
        opacity: Tokens.reducedMotion ? root.progress : 1
        color: Tokens.clockBlack
        font: root.font
        renderType: Text.CurveRendering
    }
}
