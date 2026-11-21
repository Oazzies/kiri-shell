.pragma library

// IconData: the drawings of Kiri's custom icon set, copied from design/Main.dc.html,
// design/Icons.dc.html, design/Controls.dc.html and design/Popups.dc.html. Each icon is SVG markup on its own grid (viewBox), kept as markup so
// it can be compared with the design line by line. It has two colour slots instead of
// colours: @fg@ is the ink (the container, or the tray icon's colour) and @cut@ is the
// surface colour that shows through the knocked-out glyph. shapes() turns the markup into
// paths that components/Icon.qml draws with Qt Quick Shapes, filling the slots from Tokens,
// so no colour lives here. Path coordinates are drawing data on the icon grid, not layout
// sizes. Pure JS, so qmltestrunner can test it.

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

    // Places and files (40 grid), design/Icons.dc.html "Set · places and files". The shell
    // doesn't draw them; scripts/gen-themes puts them in the Kiri icon theme for file managers.
    "home": {
        "w": 40,
        "h": 40,
        "body": '<path d="M2 9a3 3 0 0 1 3-3h10l4 4h16a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3z" fill="@fg@"/><path d="M20 15l-8 6.5V29h5v-5h6v5h5v-7.5z" fill="@cut@"/>'
    },
    "documents": {
        "w": 40,
        "h": 40,
        "body": '<path d="M2 9a3 3 0 0 1 3-3h10l4 4h16a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3z" fill="@fg@"/><path d="M13 20h14M13 25h14M13 30h9" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/>'
    },
    "downloads": {
        "w": 40,
        "h": 40,
        "body": '<path d="M2 9a3 3 0 0 1 3-3h10l4 4h16a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3z" fill="@fg@"/><path d="M20 16v11M15 22.5l5 5 5-5M14 31h12" fill="none" stroke="@cut@" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'
    },
    "pictures": {
        "w": 40,
        "h": 40,
        "body": '<path d="M2 9a3 3 0 0 1 3-3h10l4 4h16a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3z" fill="@fg@"/><path d="M11 30l7-10 5 6 3-3.5 5 7.5z" fill="@cut@"/><circle cx="27" cy="18" r="2.2" fill="@cut@"/>'
    },
    "textFile": {
        "w": 40,
        "h": 40,
        "body": '<path d="M7 3h18l8 8v23a3 3 0 0 1-3 3H10a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3z" fill="@fg@"/><path d="M25 3v8h8z" fill="@cut@"/><path d="M12.5 18h15M12.5 23h15M12.5 28h10" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/>'
    },
    "image": {
        "w": 40,
        "h": 40,
        "body": '<path d="M7 3h18l8 8v23a3 3 0 0 1-3 3H10a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3z" fill="@fg@"/><path d="M25 3v8h8z" fill="@cut@"/><path d="M11.5 31l6-8 4 5 2.5-3 4.5 6z" fill="@cut@"/><circle cx="24" cy="18.5" r="2" fill="@cut@"/>'
    },
    "archive": {
        "w": 40,
        "h": 40,
        "body": '<rect x="2" y="2" width="36" height="36" rx="6" fill="@fg@"/><path d="M20 6v4M20 13v4M20 20v4" stroke="@cut@" stroke-width="2.6" stroke-linecap="round"/><rect x="16" y="25" width="8" height="8" rx="2" fill="@cut@"/>'
    },
    "trash": {
        "w": 40,
        "h": 40,
        "body": '<path d="M7 9h26l-2 26a2 2 0 0 1-2 2H11a2 2 0 0 1-2-2z" fill="@fg@"/><rect x="4" y="5" width="32" height="4" rx="2" fill="@fg@"/><path d="M16 15v16M24 15v16" stroke="@cut@" stroke-width="2.4" stroke-linecap="round"/>'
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
    // Not in the design, which draws no muted state: the volume speaker with a cross where
    // its waves are.
    "volumeMuted": {
        "w": 16,
        "h": 16,
        "body": '<path d="M2 6h3l4-3.5v11L5 10H2z" fill="@fg@"/><path d="M11 6l4 4M15 6l-4 4" fill="none" stroke="@fg@" stroke-width="1.4" stroke-linecap="round"/>'
    },
    // Quick settings (design/Popups.dc.html): the Bluetooth tile, and the footer's log out
    // and power off buttons.
    "bluetooth": {
        "w": 24,
        "h": 24,
        "body": '<path d="M7 7l10 10-5 5V2l5 5L7 17" fill="none" stroke="@fg@" stroke-width="2.2" stroke-linejoin="round"/>'
    },
    "logout": {
        "w": 16,
        "h": 16,
        "body": '<path d="M2 2h6v12H2z" fill="@fg@"/><path d="M10 5l3 3-3 3M6 8h7" fill="none" stroke="@fg@" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>'
    },
    "power": {
        "w": 16,
        "h": 16,
        "body": '<path d="M8 1.5v6" fill="none" stroke="@fg@" stroke-width="2" stroke-linecap="round"/><path d="M4.2 4.2a5.4 5.4 0 1 0 7.6 0" fill="none" stroke="@fg@" stroke-width="2" stroke-linecap="round"/>'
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
    },

    // The tick of a checked checkbox (12 grid), design/Controls.dc.html "Selection".
    "tick": {
        "w": 12,
        "h": 12,
        "body": '<path d="M2.5 6.2l2.3 2.3 4.7-5" fill="none" stroke="@fg@" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>'
    },

    // Calendar month buttons (16 grid), design/Popups.dc.html.
    "chevronLeft": {
        "w": 16,
        "h": 16,
        "body": '<path d="M10.5 2.5L5 8l5.5 5.5z" fill="@fg@"/>'
    },
    "chevronRight": {
        "w": 16,
        "h": 16,
        "body": '<path d="M5.5 2.5L11 8l-5.5 5.5z" fill="@fg@"/>'
    },
    // The launcher (design/Launcher.dc.html): the search field's magnifier, Restart in the
    // footer, and the footer's user picture.
    "search": {
        "w": 16,
        "h": 16,
        "body": '<circle cx="6.5" cy="6.5" r="4.5" fill="none" stroke="@fg@" stroke-width="1.9"/><path d="M10 10l4.5 4.5" stroke="@fg@" stroke-width="2" stroke-linecap="round"/>'
    },
    "restart": {
        "w": 16,
        "h": 16,
        "body": '<path d="M13.5 8A5.5 5.5 0 1 1 11.6 3.8" fill="none" stroke="@fg@" stroke-width="1.9" stroke-linecap="round"/><path d="M12 1v3.5H8.5" fill="none" stroke="@fg@" stroke-width="1.9" stroke-linecap="round"/>'
    },
    // The lock screen (design/Lock.dc.html): the password row's submit arrow and the battery
    // chip. Sleep uses "night", the same moon.
    "arrow": {
        "w": 16,
        "h": 16,
        "body": '<path d="M2.5 8h11M9 3.5L13.5 8 9 12.5" fill="none" stroke="@fg@" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
    },
    "battery": {
        "w": 28,
        "h": 16,
        "body": '<rect x="1" y="2" width="23" height="12" rx="2" fill="none" stroke="@fg@" stroke-width="1.8"/><path d="M26 6v4" fill="none" stroke="@fg@" stroke-width="1.8"/><rect x="4" y="5" width="16" height="6" fill="@fg@"/>'
    },
    "avatar": {
        "w": 40,
        "h": 40,
        "body": '<circle cx="20" cy="20" r="18" fill="@fg@"/><circle cx="20" cy="15.5" r="5.5" fill="@cut@"/><path d="M9.5 31a10.5 9 0 0 1 21 0z" fill="@cut@"/>'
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
 * Returns the icon as a list of parts to paint in order, each
 * { d, fill, stroke, width, cap, join, dash }, or [] for an unknown name:
 * - d: SVG path data on the icon's grid (circles and rects are converted to paths);
 * - fill, stroke: "fg", "cut" or "none" (a missing attribute is "none": the design only
 *   leaves fill out on straight strokes, which have nothing to fill);
 * - width: the stroke width on the grid;
 * - cap: "butt", "round" or "square"; join: "miter", "round" or "bevel" (SVG's names);
 * - dash: the dash pattern in multiples of the stroke width, as Qt wants it, or [];
 * - miterLimit: SVG's default, 4 (the design never sets one; Qt's own default is 2).
 * An element or attribute it doesn't know is returned as { error } so a test catches it.
 */
function shapes(name) {
    return has(name) ? parse(ICONS[name].body) : [];
}

/**
 * Converts SVG body markup into parts, as shapes() describes. Only self-closing elements
 * are read; anything else left over (such as the design's `<path ...></path>` form) becomes
 * an { error } part rather than being dropped. Exported for the unit tests.
 */
function parse(body) {
    const parts = [];
    const elements = /<(\w+)\s([^>]*?)\/>/g;
    let m;
    while ((m = elements.exec(body)) !== null)
        parts.push(toPart(m[1], attributes(m[2])));
    const rest = body.replace(elements, "").trim();
    if (rest !== "")
        parts.push({
            "error": "markup it can't read: " + rest.slice(0, 40)
        });
    return parts;
}

const KNOWN = ["d", "cx", "cy", "r", "x", "y", "width", "height", "rx", "fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin", "stroke-dasharray"];

function attributes(text) {
    const attrs = {};
    const pairs = /([\w-]+)="([^"]*)"/g;
    let m;
    while ((m = pairs.exec(text)) !== null)
        attrs[m[1]] = m[2];
    return attrs;
}

function paint(value) {
    if (value === undefined || value === "none")
        return "none";
    if (value === FG)
        return "fg";
    if (value === CUT)
        return "cut";
    return null;
}

function toPart(tag, a) {
    const unknown = Object.keys(a).filter(k => KNOWN.indexOf(k) < 0);
    if (unknown.length > 0)
        return {
            "error": tag + " has unknown attribute(s) " + unknown.join(", ")
        };
    let d;
    if (tag === "path")
        d = a.d;
    else if (tag === "circle")
        d = circlePath(Number(a.cx), Number(a.cy), Number(a.r));
    else if (tag === "rect")
        d = rectPath(Number(a.x || 0), Number(a.y || 0), Number(a.width), Number(a.height), Number(a.rx || 0));
    else
        return {
            "error": "unknown element <" + tag + ">"
        };
    const fill = paint(a.fill);
    const stroke = paint(a.stroke);
    if (fill === null || stroke === null || !d)
        return {
            "error": tag + " has a colour that isn't a slot, or no shape"
        };
    const width = a["stroke-width"] === undefined ? 1 : Number(a["stroke-width"]);
    let dash = a["stroke-dasharray"] ? a["stroke-dasharray"].trim().split(/[\s,]+/).map(v => Number(v) / width) : [];
    // SVG repeats an odd-length dash list to make it even; Qt doesn't.
    if (dash.length % 2 === 1)
        dash = dash.concat(dash);
    return {
        "d": d,
        "fill": fill,
        "stroke": stroke,
        "width": width,
        "cap": a["stroke-linecap"] || "butt",
        "join": a["stroke-linejoin"] || "miter",
        "dash": dash,
        "miterLimit": 4
    };
}

// SVG draws a circle clockwise from its rightmost point, which matters for where dashes fall.
function circlePath(cx, cy, r) {
    return "M" + (cx + r) + " " + cy + "A" + r + " " + r + " 0 1 1 " + (cx - r) + " " + cy + "A" + r + " " + r + " 0 1 1 " + (cx + r) + " " + cy + "Z";
}

// SVG draws a rect clockwise from the end of its top-left corner; rx is clamped to half the
// side, and ry follows rx as the design never sets it.
function rectPath(x, y, w, h, rx) {
    const r = Math.min(rx, w / 2, h / 2);
    if (r <= 0)
        return "M" + x + " " + y + "H" + (x + w) + "V" + (y + h) + "H" + x + "Z";
    const arc = "A" + r + " " + r + " 0 0 1 ";
    return "M" + (x + r) + " " + y + "H" + (x + w - r) + arc + (x + w) + " " + (y + r) + "V" + (y + h - r) + arc + (x + w - r) + " " + (y + h) + "H" + (x + r) + arc + x + " " + (y + h - r) + "V" + (y + r) + arc + (x + r) + " " + y + "Z";
}
