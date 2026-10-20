.pragma library

// IconData: the drawings of Greige's custom icon set, copied from design/Main.dc.html and
// design/Icons.dc.html. Each icon is SVG markup on its own grid (viewBox), with two colour
// slots instead of colours: @fg@ is the ink (the container, or the tray icon's colour) and
// @cut@ is the surface colour that shows through the knocked-out glyph. components/Icon.qml
// fills them from Tokens, so no colour lives here. Path coordinates are drawing data on the
// icon grid, not layout sizes. Pure JS, so qmltestrunner can test it.

/** Colour slot for the icon's ink. */
const FG = "@fg@";
/** Colour slot for the cut-out glyph (the surface colour). */
const CUT = "@cut@";

// name: { w, h, body }. App icons use the 40 grid, tray and bar icons the 16 grid (a few bar
// glyphs have their own small grids, as drawn).
const ICONS = {
    // Apps (40 grid), design/Icons.dc.html "Set · apps".
    "settings": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="16" fill="none" stroke="@fg@" stroke-width="3.5" stroke-dasharray="4.2 2.1"/><circle cx="20" cy="20" r="11.5" fill="@fg@"/><circle cx="20" cy="20" r="7" fill="@cut@"/>'
    },
    "monitor": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="4" width="36" height="32" rx="5" fill="@fg@"/><path d="M7 21h7l3-6 5 12 3-6h8" fill="none" stroke="@cut@" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>'
    },
    "mixer": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="18" fill="@fg@"/><path d="M13 10v20M20 10v20M27 10v20" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/><rect x="10" y="22" width="6" height="5" rx="1.5" fill="@cut@"/><rect x="17" y="13" width="6" height="5" rx="1.5" fill="@cut@"/><rect x="24" y="19" width="6" height="5" rx="1.5" fill="@cut@"/>'
    },
    "games": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="18" fill="@fg@"/><path d="M8 17.5a5 5 0 0 1 5-4.5h14a5 5 0 0 1 5 4.5l1 6.5a3.4 3.4 0 0 1-6 2.6L25 24H15l-2 2.6a3.4 3.4 0 0 1-6-2.6z" fill="@cut@"/><path d="M14 16.5v5M11.5 19h5" stroke="@fg@" stroke-width="2" stroke-linecap="round"/><circle cx="25" cy="18" r="1.4" fill="@fg@"/><circle cx="28" cy="20.5" r="1.4" fill="@fg@"/>'
    },
    "files": {
        "w": 40,
        "h": 40,
        "body": '<path d="M2 9a3 3 0 0 1 3-3h10l4 4h16a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3z" fill="@fg@"/><path d="M14 30l5-9h17l-5 9z" fill="@cut@"/>'
    },
    "terminal": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="4" width="36" height="32" rx="5" fill="@fg@"/><path d="M9 13l6 5-6 5" fill="none" stroke="@cut@" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/><path d="M18 27h12" stroke="@cut@" stroke-width="2.6" stroke-linecap="round"/>'
    },
    "notes": {
        "w": 40,
        "h": 40,
        "body": '<rect x="4" y="3" width="32" height="34" rx="5" fill="@fg@"/><rect x="9" y="8" width="5" height="24" rx="1.5" fill="@cut@"/><path d="M18 11h12M18 17h12M18 23h12M18 29h8" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/>'
    },
    "browser": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="18" fill="@fg@"/><circle cx="20" cy="20" r="12" fill="none" stroke="@cut@" stroke-width="2.2"/><path d="M8 20h24M20 8c-5 4-5 20 0 24M20 8c5 4 5 20 0 24" fill="none" stroke="@cut@" stroke-width="2.2"/>'
    },
    "code": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="4" width="36" height="32" rx="5" fill="@fg@"/><path d="M14 13l-6 7 6 7M26 13l6 7-6 7M22.5 10l-5 20" fill="none" stroke="@cut@" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>'
    },
    "music": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="18" fill="@fg@"/><path d="M16 27V12l12-2.5v14" fill="none" stroke="@cut@" stroke-width="2.4" stroke-linejoin="round"/><circle cx="13" cy="27" r="3.5" fill="@cut@"/><circle cx="25" cy="24" r="3.5" fill="@cut@"/>'
    },
    "screenshot": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="2" width="36" height="36" rx="6" fill="@fg@"/><path d="M20 9v22M10.5 14.5l19 11M29.5 14.5l-19 11" stroke="@cut@" stroke-width="4" stroke-linecap="round"/>'
    },
    "night": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="17" fill="@fg@"/><circle cx="23.5" cy="17" r="13" fill="@cut@"/><circle cx="22" cy="18.5" r="10" fill="@fg@"/>'
    },
    // Not in the design: the fallback for an app with no icon. The "Screen" container from
    // Icons.dc.html ("apps that are a window"), with an empty title strip cut out.
    "app": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="4" width="36" height="32" rx="5" fill="@fg@"/><path d="M9 12h22" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/>'
    },

    // Tray (16 grid), design/Icons.dc.html "Set · tray" and the bar in design/Main.dc.html.
    "network": {
        "w": 16,
        "h": 16,
        "body": '<path d="M8 14L0.8 5.2a11 11 0 0 1 14.4 0z" fill="@fg@"/>'
    },
    "volume": {
        "w": 16,
        "h": 16,
        "body": '<path d="M2 6h3l4-3.5v11L5 10H2z" fill="@fg@"/><path d="M11 5.5a3.5 3.5 0 0 1 0 5M12.8 3.5a6.3 6.3 0 0 1 0 9" fill="none" stroke="@fg@" stroke-width="1.4" stroke-linecap="round"/>'
    },
    "brightness": {
        "w": 16,
        "h": 16,
        "body": '<circle cx="8" cy="8" r="3.6" fill="@fg@"/><path d="M8 1v2M8 13v2M1 8h2M13 8h2M3 3l1.4 1.4M11.6 11.6L13 13M3 13l1.4-1.4M11.6 4.4L13 3" stroke="@fg@" stroke-width="1.5" stroke-linecap="round"/>'
    },
    // The bar's clipboard (Main.dc.html), which adds the clip to the tray set's board.
    "clipboard": {
        "w": 16,
        "h": 16,
        "body": '<rect x="3" y="2.5" width="10" height="12" rx="1.5" fill="@fg@"/><rect x="5.5" y="1" width="5" height="3" rx="1" fill="@fg@" stroke="@cut@" stroke-width="1"/><path d="M5.5 8h5M5.5 11h3.5" stroke="@cut@" stroke-width="1.4"/>'
    },
    "alerts": {
        "w": 16,
        "h": 16,
        "body": '<path d="M3 11V7a5 5 0 0 1 10 0v4l1.5 1.5h-13z" fill="@fg@"/><path d="M6.5 14.5h3" stroke="@fg@" stroke-width="1.6" stroke-linecap="round"/>'
    },
    "lock": {
        "w": 16,
        "h": 16,
        "body": '<rect x="2.5" y="7" width="11" height="8" rx="1.5" fill="@fg@"/><path d="M5 7V5a3 3 0 0 1 6 0v2" fill="none" stroke="@fg@" stroke-width="1.8"/>'
    },
    "updates": {
        "w": 16,
        "h": 16,
        "body": '<circle cx="8" cy="8" r="7" fill="@fg@"/><path d="M8 4v6M5.5 7.5L8 10l2.5-2.5M5 12h6" fill="none" stroke="@cut@" stroke-width="1.5"/>'
    },
    "display": {
        "w": 16,
        "h": 16,
        "body": '<rect x="1" y="2.5" width="14" height="9.5" rx="1" fill="none" stroke="@fg@" stroke-width="1.6"/><path d="M5 14.5h6" stroke="@fg@" stroke-width="1.6"/>'
    },
    "showDesktop": {
        "w": 16,
        "h": 16,
        "body": '<rect x="2" y="8" width="12" height="5" rx="1" fill="@fg@"/>'
    },
    "clockChevrons": {
        "w": 16,
        "h": 16,
        "body": '<path d="M3 3l5 4 5-4" fill="none" stroke="@fg@" stroke-width="2.2" stroke-linejoin="round"/><path d="M3 9l5 4 5-4" fill="none" stroke="@fg@" stroke-width="2.2" stroke-linejoin="round"/>'
    },
    "traffic": {
        "w": 10,
        "h": 20,
        "body": '<path d="M5 2v16M2 5l3-3 3 3M2 15l3 3 3-3" fill="none" stroke="@fg@" stroke-width="1.6"/>'
    },
    "dropdown": {
        "w": 12,
        "h": 12,
        "body": '<path d="M1.5 4h9L6 9z" fill="@fg@"/>'
    }
};

/** Returns true if an icon with this name exists. */
function has(name) {
    return Object.prototype.hasOwnProperty.call(ICONS, name);
}

/** Returns every icon name. */
function names() {
    return Object.keys(ICONS);
}

/** Returns the icon's grid as { w, h }, or null for an unknown name. */
function grid(name) {
    return has(name) ? {
        "w": ICONS[name].w,
        "h": ICONS[name].h
    } : null;
}

/**
 * Returns the complete SVG document for the icon, with the colour slots filled in, or an
 * empty string for an unknown name. fg and cut are colour strings, taken from Tokens.
 */
function svg(name, fg, cut) {
    if (!has(name))
        return "";
    const icon = ICONS[name];
    const body = icon.body.split(FG).join(fg).split(CUT).join(cut);
    return '<svg xmlns="http://www.w3.org/2000/svg" width="' + icon.w + '" height="' + icon.h + '" viewBox="0 0 ' + icon.w + " " + icon.h + '">' + body + "</svg>";
}
