.pragma library

// FontCheck: tells whether the font Qt picked is the one asked for. Qt falls back to another
// family, or to the nearest weight of the right family, without saying so; services/Fonts.qml
// compares what it asked for with what Qt reports (FontInfo) and logs the difference. Pure
// JS, so qmltestrunner can test it.

// The OpenType names of the standard weights (the usWeightClass table in the OpenType
// spec's OS/2 chapter), which fonts use as their style names.
const styleNames = {
    "100": "Thin",
    "200": "ExtraLight",
    "300": "Light",
    "400": "Regular",
    "500": "Medium",
    "600": "SemiBold",
    "700": "Bold",
    "800": "ExtraBold",
    "900": "Black"
};

/** Returns the style name of weight `weight` (100 to 900), such as "ExtraBold", or "". */
function styleName(weight) {
    return styleNames[String(weight)] ?? "";
}

/**
 * Returns true if the face Qt picked (family `gotFamily`, style `gotStyle`) is `family` at
 * `weight`. Style names are compared without case and spaces, since fonts write "Extra Bold"
 * and "ExtraBold" both.
 */
function matches(family, weight, gotFamily, gotStyle) {
    const squash = s => String(s).replace(/\s+/g, "").toLowerCase();
    return gotFamily === family && squash(gotStyle) === squash(styleName(weight));
}
