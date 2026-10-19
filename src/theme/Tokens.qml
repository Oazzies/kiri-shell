pragma Singleton

import QtQuick
import Quickshell

// Tokens: every visual value of Greige in one place: colours, type, sizes, radii, motion
// and the terminal palette. The values are read from design/*.dc.html, which is the spec.
// No other file may contain a colour, pixel size or duration literal. Phases add tokens
// here as they build each surface.
Singleton {
    id: root

    // Palette: the nine swatches in design/Tokens.dc.html.

    /// Near-black for the big clock and Montserrat headlines.
    readonly property color clockBlack: "#141414"
    /// Dark brown: icon containers, selected/on fills, primary buttons.
    readonly property color ink: "#3B3934"
    /// Secondary text, captions, muted calendar days.
    readonly property color inkSoft: "#5C584E"
    /// 1 px borders on bar, dock, cards and buttons.
    readonly property color border: "#B8B19C"
    /// Desktop background and track/unfilled colour.
    readonly property color wallpaper: "#C5BEA9"
    /// Hover fill on panel surfaces (bar and dock buttons).
    readonly property color hover: "#CFC8B3"
    /// Top bar, dock and title bar fill.
    readonly property color panel: "#DCD6C4"
    /// Popups, cards, menus and the launcher.
    readonly property color popup: "#E3DED0"
    /// The sun. Red appears only for the sun, today, warnings and destructive actions.
    readonly property color sunRed: "#E2473D"

    // Palette: colours the design uses beyond the swatches, named by the role they play there.

    /// Default text colour on every surface.
    readonly property color text: "#2E2C28"
    /// Stronger outline: windows, menus, unchecked boxes, toggles; also disabled text.
    readonly property color borderStrong: "#8E8873"
    /// Hover fill on popup surfaces and the segmented-control track.
    readonly property color hoverOnPopup: "#D3CCB8"
    /// Today in the calendar, destructive buttons, close-button hover.
    readonly property color dangerFill: "#C23A30"
    /// Error messages and destructive menu items.
    readonly property color dangerText: "#A3302A"
    /// Text on a dangerFill background.
    readonly property color onDanger: "#FFFFFF"
    /// Selected item background inside app windows (Files mock); for app theming.
    readonly property color appSelection: "#D9D3C3"
    /// Sun colour choices offered by the design (Main.dc.html wallpaper props).
    readonly property list<color> sunColorOptions: ["#E2473D", "#C9783E", "#3B3934", "#7B8A6E"]

    // Type (design/Tokens.dc.html): Montserrat for big moments, Noto Sans for everything else,
    // JetBrains Mono in the terminal.

    /// Display family: clock, big numbers, section headings.
    readonly property string fontDisplay: "Montserrat"
    /// UI family for body, menus, buttons and titles.
    readonly property string fontUi: "Noto Sans"
    /// Terminal family.
    readonly property string fontMono: "JetBrains Mono"
    /// Captions, secondary labels, timestamps.
    readonly property int fontSizeCaption: 12
    /// Body, menus and buttons (KDE default size).
    readonly property int fontSizeBody: 13
    /// Titles in windows and cards; terminal text.
    readonly property int fontSizeTitle: 14
    /// Top-bar clock and launcher search field.
    readonly property int fontSizeBarClock: 15
    /// Montserrat Bold section headings and the OSD value.
    readonly property int fontSizeHeading: 16
    /// Desktop date line under the big clock.
    readonly property int fontSizeDateLine: 18
    /// Lock-screen password field.
    readonly property int fontSizePassword: 22
    /// Lock-screen user name.
    readonly property int fontSizeLockUser: 52
    /// Calendar popup clock.
    readonly property int fontSizeCalendarClock: 64
    /// The big desktop and lock-screen clock.
    readonly property int fontSizeDesktopClock: 224
    /// Letter spacing of Montserrat display text, as a fraction of the font size (-0.02em).
    readonly property real trackingDisplay: -0.02
    /// Letter spacing of the uppercase desktop date line (0.42em).
    readonly property real trackingDateLine: 0.42
    /// Letter spacing of the uppercase calendar date line (0.3em).
    readonly property real trackingCalendarDate: 0.3
    /// Letter spacing of the lock-screen password field (0.3em).
    readonly property real trackingPassword: 0.3

    // Lines and radii (soft 6–10 px corners, 1 px borders, no shadows).

    /// Standard border width.
    readonly property int borderWidth: 1
    /// Keyboard focus ring and focused-field border width.
    readonly property int focusWidth: 2
    /// Top-bar buttons.
    readonly property int radiusBarButton: 4
    /// Menu items.
    readonly property int radiusMenuItem: 5
    /// Buttons, fields, icon buttons, segmented items.
    readonly property int radiusControl: 6
    /// Dock buttons, tiles, menus, swatches.
    readonly property int radiusTile: 8
    /// Popups, cards, notifications, app windows.
    readonly property int radiusPopup: 10
    /// The launcher panel.
    readonly property int radiusLauncher: 12
    /// The OSD pill (height 56 / 2).
    readonly property int radiusOsd: 28

    // Top bar (design/Main.dc.html header).

    /// Bar height including its 1 px bottom border.
    readonly property int barHeight: 26
    /// Horizontal padding inside the bar.
    readonly property int barPaddingX: 8
    /// Height of the bar's tray buttons.
    readonly property int barButtonHeight: 22
    /// Minimum width of a bar tray button.
    readonly property int barButtonMinWidth: 24
    /// Gap between tray buttons.
    readonly property int barButtonGap: 6

    // Dock (design/Main.dc.html nav), used from Phase 2.

    /// Dock width including its 1 px right border.
    readonly property int dockWidth: 62

    // Window frame (design/Window.dc.html title bar). labwc draws it, so these values reach
    // labwc through scripts/gen-labwc rather than through QML.

    /// Corner radius of an app window (labwc rounds the top corners only).
    readonly property int radiusWindow: 10
    /// Title bar height in the design, including its 1 px bottom line.
    readonly property int windowTitleHeight: 38
    /// Horizontal padding inside the title bar.
    readonly property int windowTitlePaddingX: 12
    /// Diameter of the round minimise, maximise and close buttons.
    readonly property int windowButtonSize: 20
    /// Gap between the title bar buttons.
    readonly property int windowButtonGap: 8
    /// Size of the glyph drawn inside a title bar button.
    readonly property int windowGlyphSize: 10
    /// Stroke width of the title bar button glyphs.
    readonly property real windowGlyphStroke: 1.6
    /// Space around maximised and snapped windows. None: they meet the bar and dock edge to edge.
    readonly property int windowGap: 0
    /// Weight of the window title text (CSS scale: 600 is semibold).
    readonly property int fontWeightTitle: 600

    // Motion (design/Motion.dc.html): calm and quick, no bounce, exits faster than entries.

    /// Hover, press, focus ring.
    readonly property int durationInstant: 120
    /// Toggle knob and fill. The design's example value; see docs/design-notes.md.
    readonly property int durationToggle: 160
    /// Popups, tooltips, menus.
    readonly property int durationQuick: 200
    /// Notification slide-in. The design's example value; see docs/design-notes.md.
    readonly property int durationNotification: 240
    /// Launcher open and close.
    readonly property int durationBase: 280
    /// Minimise (compositor-side, not available on labwc; kept for reference).
    readonly property int durationMinimise: 320
    /// Workspace switch, lock and desktop transitions, clock digit roll.
    readonly property int durationSlow: 400
    /// Exit animations run at this fraction of the entry duration.
    readonly property real exitFactor: 0.7
    /// With reduced motion, everything becomes a fade of this length.
    readonly property int durationReducedMotion: 120
    /// Delay before a tooltip appears.
    readonly property int tooltipDelay: 500
    /// Popups drop this far from their bar on entry.
    readonly property int motionPopupDrop: 8
    /// Notifications slide in this far from the right.
    readonly property int motionNotificationSlide: 24
    /// Smallest scale used by entry animations.
    readonly property real motionScaleFrom: 0.94
    /// Scale of a pressed dock button.
    readonly property real motionPressScale: 0.92
    /// Entry easing, cubic-bezier(.2, .8, .2, 1), as an Easing.BezierSpline curve.
    readonly property list<real> easeEnter: [0.2, 0.8, 0.2, 1, 1, 1]
    /// Exit easing, cubic-bezier(.4, 0, 1, 1).
    readonly property list<real> easeExit: [0.4, 0, 1, 1, 1, 1]
    /// Movement easing, cubic-bezier(.4, 0, .2, 1).
    readonly property list<real> easeMove: [0.4, 0, 0.2, 1, 1, 1]

    // Terminal colour scheme (design/Terminal.dc.html), used to generate app themes in Phase 7.

    /// Terminal background.
    readonly property color terminalBackground: "#E3DED0"
    /// Terminal foreground text.
    readonly property color terminalForeground: "#2E2C28"
    /// Terminal cursor.
    readonly property color terminalCursor: "#3B3934"
    /// Terminal selection background.
    readonly property color terminalSelection: "#CFC8B3"
    /// ANSI colours 0–7: black, red, green, yellow, blue, magenta, cyan, white.
    readonly property list<color> terminalNormal: ["#2E2C28", "#A3302A", "#4F6A2E", "#765808", "#2F5A7A", "#7E3F6E", "#2C6B66", "#66625A"]
    /// ANSI colours 8–15, a step darker, meant for use with bold.
    readonly property list<color> terminalBright: ["#141414", "#8E2A24", "#425A26", "#634A07", "#264B66", "#6A345C", "#245955", "#3B3934"]
}
