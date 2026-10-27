pragma Singleton

import QtQuick
import Quickshell
import "FontCheck.js" as FontCheck
import qs.theme

// Fonts: checks that the fonts the design names are installed in the weights the shell
// draws them in. Qt quietly falls back to another font, or to the nearest weight, so a
// missing font would only show as a clock in the wrong typeface; this logs it once instead,
// however many screens draw it.
Singleton {
    id: root

    // Whether the check has run; it logs at most once per session.
    property bool displayChecked: false

    /// Checks the display font (the desktop's clock and date line) the first time it's
    /// called, and logs one warning naming the faces Qt replaced. Later calls do nothing.
    function checkDisplay(): void {
        if (root.displayChecked)
            return;
        root.displayChecked = true;
        const missing = [displayFace, headingFace].filter(f => !FontCheck.matches(f.font.family, f.font.weight, f.family, f.styleName)).map(f => f.font.family + " " + FontCheck.styleName(f.font.weight) + " (Qt uses " + f.family + " " + f.styleName + ")");
        if (missing.length > 0)
            console.warn(Log.fonts, "not installed: " + missing.join(", ") + "; the desktop clock won't look as designed");
    }

    FontInfo {
        id: displayFace

        font.family: Tokens.fontDisplay
        font.weight: Tokens.fontWeightDisplay
    }

    FontInfo {
        id: headingFace

        font.family: Tokens.fontDisplay
        font.weight: Tokens.fontWeightHeading
    }
}
