pragma Singleton

import QtQuick
import Quickshell

// Tokens: every visual value of Kiri in one place: colours, type, sizes, radii, motion
// and the terminal palette. The values are read from design/*.dc.html, which is the spec.
// No other file may contain a colour, pixel size or duration literal. Phases add tokens
// here as they build each surface.
Singleton {
    id: root

    /// True shows the Dusk theme (dark), false the Kiri theme (the design's light one). Set
    /// only by services/Appearance.qml; every colour below that has a Dusk value follows it.
    property bool dusk: false

    // Palette: the nine swatches in design/Tokens.dc.html. Colours with a Kiri and a Dusk
    // value switch with `dusk`; scripts/gen-themes builds each theme's app files from one set.

    /// Near-black for the big clock and Montserrat headlines.
    readonly property color clockBlack: root.dusk ? root.clockBlackDusk : root.clockBlackKiri
    /// clockBlack in the Kiri theme.
    readonly property color clockBlackKiri: "#141414"
    /// clockBlack in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color clockBlackDusk: "#EDE8DB"
    /// Dark brown: icon containers, selected/on fills, primary buttons.
    readonly property color ink: root.dusk ? root.inkDusk : root.inkKiri
    /// ink in the Kiri theme.
    readonly property color inkKiri: "#3B3934"
    /// ink in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color inkDusk: "#D9D3C1"
    /// Secondary text, captions, muted calendar days.
    readonly property color inkSoft: root.dusk ? root.inkSoftDusk : root.inkSoftKiri
    /// inkSoft in the Kiri theme.
    readonly property color inkSoftKiri: "#5C584E"
    /// inkSoft in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color inkSoftDusk: "#AEA794"
    /// 1 px borders on bar, dock, cards and buttons.
    readonly property color border: root.dusk ? root.borderDusk : root.borderKiri
    /// border in the Kiri theme.
    readonly property color borderKiri: "#B8B19C"
    /// border in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color borderDusk: "#47433B"
    /// Desktop background and track/unfilled colour.
    readonly property color wallpaper: root.dusk ? root.wallpaperDusk : root.wallpaperKiri
    /// wallpaper in the Kiri theme.
    readonly property color wallpaperKiri: "#C5BEA9"
    /// wallpaper in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color wallpaperDusk: "#24221E"
    /// Hover fill on panel surfaces (bar and dock buttons).
    readonly property color hover: root.dusk ? root.hoverDusk : root.hoverKiri
    /// hover in the Kiri theme.
    readonly property color hoverKiri: "#CFC8B3"
    /// hover in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color hoverDusk: "#3A3731"
    /// The hover colour at zero opacity: what a hover tint fades from and to. Qt blends
    /// colour and alpha separately, so fading from "transparent" (black at zero opacity)
    /// would darken the tint halfway.
    readonly property color hoverClear: Qt.rgba(root.hover.r, root.hover.g, root.hover.b, 0)
    /// Top bar, dock and title bar fill.
    readonly property color panel: root.dusk ? root.panelDusk : root.panelKiri
    /// panel in the Kiri theme.
    readonly property color panelKiri: "#DCD6C4"
    /// panel in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color panelDusk: "#2E2B26"
    /// Popups, cards, menus and the launcher.
    readonly property color popup: root.dusk ? root.popupDusk : root.popupKiri
    /// popup in the Kiri theme.
    readonly property color popupKiri: "#E3DED0"
    /// popup in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color popupDusk: "#35322C"
    /// The sun. Red appears only for the sun, today, warnings and destructive actions.
    readonly property color sunRed: "#E2473D"

    // Palette: colours the design uses beyond the swatches, named by the role they play there.

    /// Default text colour on every surface.
    readonly property color text: root.dusk ? root.textDusk : root.textKiri
    /// text in the Kiri theme.
    readonly property color textKiri: "#2E2C28"
    /// text in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color textDusk: "#E6E1D3"
    /// Stronger outline: windows, menus, unchecked boxes, toggles; also disabled text.
    readonly property color borderStrong: root.dusk ? root.borderStrongDusk : root.borderStrongKiri
    /// borderStrong in the Kiri theme.
    readonly property color borderStrongKiri: "#8E8873"
    /// borderStrong in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color borderStrongDusk: "#757063"
    /// Hover fill on popup surfaces and the segmented-control track.
    readonly property color hoverOnPopup: root.dusk ? root.hoverOnPopupDusk : root.hoverOnPopupKiri
    /// hoverOnPopup in the Kiri theme.
    readonly property color hoverOnPopupKiri: "#D3CCB8"
    /// hoverOnPopup in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color hoverOnPopupDusk: "#403C35"
    /// Today in the calendar, destructive buttons, close-button hover.
    readonly property color dangerFill: "#C23A30"
    /// Error messages and destructive menu items.
    readonly property color dangerText: root.dusk ? root.dangerTextDusk : root.dangerTextKiri
    /// dangerText in the Kiri theme.
    readonly property color dangerTextKiri: "#A3302A"
    /// dangerText in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color dangerTextDusk: "#F2857A"
    /// Text on a dangerFill background.
    readonly property color onDanger: "#FFFFFF"
    /// Selected item background inside app windows (Files mock); for app theming.
    readonly property color appSelection: root.dusk ? root.appSelectionDusk : root.appSelectionKiri
    /// appSelection in the Kiri theme.
    readonly property color appSelectionKiri: "#D9D3C3"
    /// appSelection in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color appSelectionDusk: "#3F3B34"
    // App logos in Kiri's style (ADR 0010): the logo cut out of an ink shape, made once by
    // scripts/kiri-icons. Containers and glyph boxes are design/Icons.dc.html's, on its 40 px
    // grid; an app whose logo can't be converted shows its initials in the container for its
    // kind (rule 1).

    /// Size in px of the converted icon files, enough for the largest app icon (the
    /// launcher's 48 px tiles) at a scale of 2.
    readonly property int appIconFileSize: 96
    /// The design's icon grid, in units (viewBox 0 0 40 40).
    readonly property int appIconGrid: 40
    /// Container for services, media, network and games: circle Ø36.
    readonly property string appIconCircle: "M2 20a18 18 0 1 0 36 0a18 18 0 1 0 -36 0z"
    /// Where the circle's glyph goes: x, y, width, height (inside r13).
    readonly property list<real> appIconCircleGlyph: [7, 7, 26, 26]
    /// Container for apps that are a window (terminal, editor, monitor): screen 36×32 r5.
    readonly property string appIconScreen: "M7 4h26a5 5 0 0 1 5 5v22a5 5 0 0 1 -5 5h-26a5 5 0 0 1 -5 -5v-22a5 5 0 0 1 5 -5z"
    /// Where the screen's glyph goes.
    readonly property list<real> appIconScreenGlyph: [7, 9, 26, 22]
    /// Container for documents: page 26×34 with a folded corner.
    readonly property string appIconPage: "M7 3h18l8 8v23a3 3 0 0 1-3 3H10a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3z"
    /// The page's folded corner, cut out of it.
    readonly property string appIconPageFold: "M25 3v8h8z"
    /// Where the page's glyph goes.
    readonly property list<real> appIconPageGlyph: [12, 14, 16, 18]
    /// Container for utilities: tool 36×36 r6.
    readonly property string appIconTool: "M8 2h24a6 6 0 0 1 6 6v24a6 6 0 0 1 -6 6h-24a6 6 0 0 1 -6 -6v-24a6 6 0 0 1 6 -6z"
    /// Where the tool's glyph goes.
    readonly property list<real> appIconToolGlyph: [7, 7, 26, 26]
    /// Height of one initial as a share of its glyph box (not in the design; chosen in
    /// Phase 10).
    readonly property real appIconLetterOne: 0.75
    /// Height of two initials as a share of their glyph box (not in the design).
    readonly property real appIconLetterTwo: 0.6
    /// Weight of the initials, in Noto Sans (not in the design: bold to survive the cut).
    readonly property int appIconLetterWeight: 700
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
    /// Montserrat ExtraBold: the big clocks and display numbers.
    readonly property int fontWeightDisplay: 800
    /// Montserrat Bold: section headings, the desktop date line.
    readonly property int fontWeightHeading: 700
    /// Medium: button labels.
    readonly property int fontWeightButton: 500
    /// SemiBold: field labels, the selected tab and segmented option.
    readonly property int fontWeightEmphasis: 600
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
    /// Gap between the focus ring and the control it surrounds.
    readonly property int focusOffset: 1

    // Controls (design/Controls.dc.html; the slider from design/Popups.dc.html).

    /// Padding inside a settings card (the white-ish panels that hold controls).
    readonly property int cardPadding: 18
    /// Gap between the rows of a settings card.
    readonly property int cardGap: 14
    /// Height of buttons, fields, tabs and icon buttons.
    readonly property int controlHeight: 36
    /// Horizontal padding inside a text button.
    readonly property int buttonPaddingX: 16
    /// Horizontal padding inside a text field.
    readonly property int fieldPaddingX: 12
    /// Gap between buttons placed side by side.
    readonly property int buttonGap: 8
    /// Size of an icon inside a button or icon button.
    readonly property int controlIconSize: 16
    /// Height of a menu item.
    readonly property int menuItemHeight: 32
    /// Horizontal padding inside a menu item.
    readonly property int menuItemPaddingX: 10
    /// Padding between a menu's outline and its items.
    readonly property int menuPadding: 4
    /// Width of a menu.
    readonly property int menuWidth: 240
    /// Space above and below a menu separator.
    readonly property int menuSeparatorMarginY: 4
    /// Inset of a menu separator from the item edges.
    readonly property int menuSeparatorMarginX: 6
    /// Size of a checkbox or radio button (design/Controls.dc.html "Selection"); menus draw
    /// their check marks with it.
    readonly property int selectionSize: 20
    /// Corner radius of a checkbox.
    readonly property int selectionCheckboxRadius: 5
    /// Size of the tick inside a checked checkbox.
    readonly property int selectionTickSize: 12
    /// Outline width of an unchecked checkbox or radio button.
    readonly property real selectionBorderWidth: 1.5
    /// Ring width of a checked radio button, around its light centre.
    readonly property int selectionRadioRing: 6
    /// Gap between a checkbox or radio button and its label.
    readonly property int selectionGap: 10
    /// Size of the chevron at a menu entry that opens a submenu, and before "Back".
    readonly property int menuChevronSize: 12
    /// Height of a segmented-control option.
    readonly property int segmentedHeight: 32
    /// Padding around the options inside the segmented-control track.
    readonly property int segmentedPadding: 4
    /// Gap between segmented-control options.
    readonly property int segmentedGap: 4
    /// Toggle switch width.
    readonly property int toggleWidth: 44
    /// Toggle switch height.
    readonly property int toggleHeight: 24
    /// Diameter of the toggle knob.
    readonly property int toggleKnobSize: 18
    /// Padding between the toggle track and its knob when on (no border).
    readonly property int toggleOnPadding: 3
    /// Padding between the toggle border and its knob when off (inside the 1 px border).
    readonly property int toggleOffPadding: 2
    /// Height of a slider, including room for its knob.
    readonly property int sliderHeight: 20
    /// Thickness of the slider track.
    readonly property int sliderTrackHeight: 4
    /// Diameter of the slider knob, including its ring.
    readonly property int sliderKnobSize: 16
    /// Width of the ring around the slider knob, in the popup colour.
    readonly property int sliderKnobRing: 2
    /// Vertical padding inside a tooltip.
    readonly property int tooltipPaddingY: 6
    /// Horizontal padding inside a tooltip.
    readonly property int tooltipPaddingX: 10
    /// Gap between a tooltip and the item it describes.
    readonly property int tooltipOffset: 6
    /// How far one arrow key moves a slider, as a fraction of its range.
    readonly property real sliderKeyStep: 0.05
    /// Opacity of a disabled toggle or slider. Not in the design, which only shows a disabled
    /// button (grey text); picked for Phase 2.
    readonly property real disabledOpacity: 0.5

    /// Text of a disabled control (the design's disabled button).
    readonly property color controlDisabledText: root.borderStrong
    /// Outline of a menu.
    readonly property color menuBorder: root.borderStrong
    /// The line between menu groups.
    readonly property color menuSeparator: root.wallpaper
    /// Shortcut hint on the highlighted menu item.
    readonly property color menuShortcutSelected: root.wallpaper
    /// Track behind the segmented control's options.
    readonly property color segmentedTrack: root.hoverOnPopup
    /// Track of a toggle that's off, and of a slider.
    readonly property color trackOff: root.wallpaper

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
    /// Horizontal padding inside a bar button.
    readonly property int barButtonPaddingX: 4
    /// Gap between the parts of a bar button (icon and text).
    readonly property int barButtonInnerGap: 4
    /// Size of a tray icon (16 px grid).
    readonly property int barIconSize: 16
    /// The red dot on the bar's ⋮ button while something needs attention (no network, no
    /// sound output). Not in the design (Phase 11a).
    readonly property int barWarningDotSize: 6
    /// The dot's colour: the warning red, which is the sun's.
    readonly property color barWarningDot: root.sunRed
    /// Horizontal padding inside the centre clock button.
    readonly property int barClockPaddingX: 10
    /// Gap between the clock text and its chevrons.
    readonly property int barClockGap: 14
    /// Font size of the two network traffic lines.
    readonly property int barTrafficFontSize: 10
    /// Gap between the traffic arrows and the traffic text.
    readonly property int barTrafficGap: 8
    /// Extra right padding of the traffic button.
    readonly property int barTrafficPaddingRight: 8
    /// Gap between the bar's system metrics (Phase 11a). Not in the design.
    readonly property int barMetricsGap: 10
    /// Width of the traffic arrows icon.
    readonly property int barTrafficIconWidth: 10
    /// Height of the traffic arrows icon.
    readonly property int barTrafficIconHeight: 20
    /// How often the traffic counters are read while a bar shows. Not in the design.
    readonly property int trafficInterval: 1000
    /// How often the bar's CPU, memory and GPU figures are read while it shows. Not in the
    /// design.
    readonly property int statsInterval: 2000
    /// How often the bar's storage figure is read while it shows. Not in the design.
    readonly property int statsDiskInterval: 60000
    /// How long a system metric whose source failed waits before trying again. Not in the
    /// design.
    readonly property int statsRetryInterval: 60000
    /// How long after start the first update check waits, so it doesn't compete with logging
    /// in. Not in the design.
    readonly property int updatesStartDelay: 60000
    /// How long after pacman last wrote its log the updates are checked again: an update
    /// run writes it many times. Not in the design.
    readonly property int updatesRecheckDelay: 30000
    /// How long the screens' arrangement has to stay as it is before it's saved: wdisplays
    /// applies a change in several steps. Not in the design.
    readonly property int displaySaveDelay: 3000
    /// How long after the shell starts, or a screen is plugged in or out, a change to the
    /// arrangement isn't saved: it's kanshi applying the saved layout, or labwc placing a new
    /// screen, not the user. Not in the design.
    readonly property int displaySaveGuard: 15000
    /// How many times its drawn size an app's own icon (not converted) is loaded at, so it
    /// stays sharp on a scaled screen up to this scale. Not in the design.
    readonly property int appIconLoadScale: 2
    /// How long after the icon converter couldn't work it's checked again; each check that
    /// fails doubles the wait, up to appIconRetryLast. Not in the design.
    readonly property int appIconRetryFirst: 60000
    /// The longest wait between checks of a converter that can't work. Not in the design.
    readonly property int appIconRetryLast: 3600000
    /// How many packages the updates card names ("Includes linux-cachyos and mesa").
    readonly property int updatesCardNames: 2
    /// The clipboard watcher is restarted after it stops, unless it stopped again within
    /// this long: then it's given up on. Not in the design.
    readonly property int clipboardRestartWindow: 60000
    /// How many characters of each entry cliphist lists: enough for two lines of the popup.
    readonly property int clipboardPreviewChars: 200
    /// Height of the separator before the show-desktop button.
    readonly property int barSeparatorHeight: 16
    /// Space on each side of that separator.
    readonly property int barSeparatorMarginX: 6

    // Dock (design/Main.dc.html nav).

    /// Dock width including its 1 px right border.
    readonly property int dockWidth: 62
    /// Size of a dock button.
    readonly property int dockButtonSize: 48
    /// Size of the icon inside a dock button (the 40 px icon grid).
    readonly property int dockIconSize: 40
    /// Gap between dock buttons.
    readonly property int dockGap: 19
    /// Width of the running/active indicator bar.
    readonly property int dockIndicatorWidth: 3
    /// Indicator height for an app that's running but not focused.
    readonly property int dockIndicatorRunning: 6
    /// Distance of the indicator to the left of its button.
    readonly property int dockIndicatorOffset: 6
    /// Corner radius of the indicator.
    readonly property int dockIndicatorRadius: 2

    // Desktop (design/Main.dc.html wallpaper, sun and big clock). These are positions in the
    // design's 1920×1080 frame; desktop/DesktopLayout.js scales the frame to each screen.

    /// Width of the frame the desktop is drawn in.
    readonly property int desktopFrameWidth: 1920
    /// Height of the frame the desktop is drawn in.
    readonly property int desktopFrameHeight: 1080
    /// Left edge of the sun in the frame.
    readonly property int sunX: 610
    /// Top edge of the sun in the frame.
    readonly property int sunY: 160
    /// Diameter of the sun.
    readonly property int sunSize: 710
    /// Top of the big clock's text block in the frame.
    readonly property int desktopClockTop: 78
    /// How far right of the frame's middle the clock and sun are centred (the design's
    /// padding-left: 10px on a centred column).
    readonly property int desktopCentreOffset: 5
    /// Gap between the big clock and the date line.
    readonly property int desktopDateGap: 6

    // Popups (design/Popups.dc.html, whose popups sit 40 px from the top under the 26 px bar)
    // and toasts (the notification in design/Launcher.dc.html, 38 px from the top and 16 px
    // from the right edge).
    /// Gap between the bar and a popup under it.
    readonly property int popupOffset: 14
    /// Gap between the bar and a toast under it.
    readonly property int toastOffset: 12
    /// Least distance between a popup and the screen's side edges.
    readonly property int popupEdgeMargin: 16

    // Notifications: behaviour the design implies but doesn't number.
    /// How long a toast stays when its sender leaves it to the server.
    readonly property int notificationToastDuration: 5000
    /// The most toasts on screen at once; older ones wait in the history.
    readonly property int notificationToastLimit: 3
    /// The most notifications the history keeps; older ones expire.
    readonly property int notificationHistoryLimit: 50

    // Quick settings (design/Popups.dc.html "Quick settings").
    /// Panel width.
    readonly property int quickSettingsWidth: 380
    /// Padding inside the panel.
    readonly property int quickSettingsPadding: 16
    /// Gap between the panel's sections: tiles, sliders, power profile, footer.
    readonly property int quickSettingsGap: 18
    /// Tile height.
    readonly property int tileHeight: 60
    /// Gap between tiles, across and down.
    readonly property int tileGap: 8
    /// Space inside a tile's left and right edges.
    readonly property int tilePaddingX: 14
    /// Gap between a tile's icon and its text.
    readonly property int tileContentGap: 12
    /// A tile's icon.
    readonly property int tileIconSize: 20
    /// The width of a tile's ">" that opens its Settings page (Phase 11b, not in the design),
    /// at its right edge.
    readonly property int tileDetailsWidth: 32
    /// The size of the chevron in a tile's ">".
    readonly property int tileDetailsIconSize: 12
    /// Gap between slider rows, and between a row's label, slider and value.
    readonly property int quickSettingsSliderGap: 12
    /// A slider row's label column.
    readonly property int quickSettingsSliderLabelWidth: 84
    /// A slider row's value column, right-aligned.
    readonly property int quickSettingsSliderValueWidth: 36
    /// The power profile options' height. The quick settings drawing makes them 36, where
    /// design/Controls.dc.html's segmented control is 32.
    readonly property int quickSettingsSegmentHeight: 36
    /// Space between the footer's top line and its contents.
    readonly property int quickSettingsFooterPaddingTop: 10
    /// The footer's square buttons (Lock, Log out, Power off).
    readonly property int quickSettingsFooterButtonSize: 40
    /// The footer buttons' icons.
    readonly property int quickSettingsFooterIconSize: 18
    /// Gap between the footer buttons.
    readonly property int quickSettingsFooterButtonGap: 2

    // The launcher (design/Launcher.dc.html). Colours: the panel is `popup` with a `border`
    // line; dividers are `wallpaper`; hover is `hoverOnPopup`; the chosen category is `ink`.
    // Restart and Shut down wait `sessionConfirmWindow` for their second click.

    /// The launcher panel's width.
    readonly property int launcherWidth: 780
    /// The launcher panel's height.
    readonly property int launcherHeight: 660
    /// Gap between the launcher and the dock, and between it and the bar.
    readonly property int launcherOffset: 12
    /// Padding around the search field.
    readonly property int launcherSearchPadding: 16
    /// The search field's height.
    readonly property int launcherSearchHeight: 44
    /// The magnifier's size.
    readonly property int launcherSearchIconSize: 16
    /// The magnifier's inset from the field's left and top.
    readonly property int launcherSearchIconInset: 14
    /// Where the typed text starts, from the field's left.
    readonly property int launcherSearchTextLeft: 40
    /// The typed text's padding on the right.
    readonly property int launcherSearchTextRight: 14
    /// The search field's border while it has focus.
    readonly property int launcherSearchFocusBorder: 2
    /// The categories column's width.
    readonly property int launcherCategoryWidth: 190
    /// The categories column's padding.
    readonly property int launcherCategoryPadding: 12
    /// Gap between category rows.
    readonly property int launcherCategoryGap: 2
    /// A category row's height.
    readonly property int launcherCategoryHeight: 36
    /// A category row's text inset.
    readonly property int launcherCategoryPaddingX: 12
    /// The app grid's padding.
    readonly property int launcherGridPadding: 12
    /// The app grid's columns.
    readonly property int launcherGridColumns: 4
    /// Gap between app tiles.
    readonly property int launcherGridGap: 4
    /// An app tile's height.
    readonly property int launcherTileHeight: 108
    /// An app tile's icon.
    readonly property int launcherTileIconSize: 48
    /// Gap between a tile's icon and its name.
    readonly property int launcherTileGap: 10
    /// "No apps match": its distance from the grid's top.
    readonly property int launcherEmptyTop: 24
    /// "No apps match": its distance from the grid's left.
    readonly property int launcherEmptyLeft: 12
    /// The footer's padding above and below.
    readonly property int launcherFooterPaddingY: 8
    /// The footer's padding on the right.
    readonly property int launcherFooterPaddingRight: 8
    /// The footer's padding on the left.
    readonly property int launcherFooterPaddingLeft: 16
    /// The footer's user picture.
    readonly property int launcherAvatarSize: 28
    /// Gap between the user picture and the name.
    readonly property int launcherAvatarGap: 10
    /// Padding left and right of the user's picture and name, which form a button that opens
    /// the session menu (Phase 11a). Not in the design: the picture stays where it's drawn.
    readonly property int launcherProfilePaddingX: 6
    /// The footer's square buttons (Lock, Restart, Shut down).
    readonly property int launcherFooterButtonSize: 36
    /// The footer buttons' icons.
    readonly property int launcherFooterIconSize: 16
    /// Gap between the footer buttons.
    readonly property int launcherFooterButtonGap: 2

    // The Settings window (Phase 11b). Not in the design: it's laid out like the launcher, a
    // page list on the left as the launcher's categories (launcherCategory* sizes, `ink`
    // for the chosen page), the page on `popup`, rows parted by `wallpaper` lines as in quick
    // settings, controls from design/Controls.dc.html.
    /// The window's width when it opens.
    readonly property int settingsWidth: 880
    /// The window's height when it opens.
    readonly property int settingsHeight: 620
    /// The narrowest the window can be made.
    readonly property int settingsMinWidth: 640
    /// The lowest the window can be made.
    readonly property int settingsMinHeight: 420
    /// The page list's width, as the launcher's category list.
    readonly property int settingsPageListWidth: 200
    /// Padding around a page.
    readonly property int settingsPagePadding: 28
    /// Space under a page's title.
    readonly property int settingsTitleGap: 16
    /// Space above each section heading.
    readonly property int settingsSectionGap: 24
    /// A row's padding above and below.
    readonly property int settingsRowPaddingY: 12
    /// The gap between a row's text and its control.
    readonly property int settingsRowGap: 24
    /// The width of a row's slider or segmented control.
    readonly property int settingsControlWidth: 260
    /// The width of a dropdown's button.
    readonly property int settingsChoiceWidth: 200

    // The lock screen (design/Lock.dc.html), over the desktop's sun and clock. Positions in
    // the design's 1920×1080 frame scale with the screen like the desktop's; sizes don't.
    // Colours: text and lines `clockBlack`; chips `panel` with a `border` line, `hover` on
    // hover. The password's letter spacing is `trackingPassword`, the placeholder's
    // `trackingDateLine`.

    /// Where the user's name and password start, in the design's frame.
    readonly property int lockFormTop: 540
    /// The name-and-password column's width.
    readonly property int lockFormWidth: 380
    /// Gap between the user's name and the password row.
    readonly property int lockFormGap: 26
    /// The password row's height, and the submit button's square.
    readonly property int lockRowHeight: 52
    /// The line under the password row.
    readonly property int lockRowLine: 2
    /// The line under the password row while it has the keyboard.
    readonly property int lockRowLineFocused: 4
    /// The "PASSWORD" placeholder's size.
    readonly property int lockPlaceholderSize: 13
    /// The submit arrow's size.
    readonly property int lockArrowSize: 26
    /// Gap between the password row and a problem ("Wrong password"). Not in the design.
    readonly property int lockProblemGap: 12
    /// Distance of the chips from the screen's corners.
    readonly property int lockChipMargin: 32
    /// Gap between chips.
    readonly property int lockChipGap: 8
    /// A chip's height, and the width of a chip that holds only an icon.
    readonly property int lockChipHeight: 40
    /// A chip's padding left and right of its contents.
    readonly property int lockChipPaddingX: 14
    /// Gap between a chip's icon and its text.
    readonly property int lockChipIconGap: 8
    /// A chip's icon.
    readonly property int lockChipIconSize: 16
    /// The battery chip's icon width (its height is lockChipIconSize).
    readonly property int lockBatteryIconWidth: 20

    /// How long the lock may wait for labwc to confirm it shows on every screen before the
    /// shell takes it as refused (another locker holds the lock). Not in the design.
    readonly property int lockConfirmTimeout: 10000

    // Idle dimming. Not in the design: the screens dim under a `clockBlack` veil before the
    // lock, fading in over durationSlow; any input removes it at once.

    /// How dark the idle veil is.
    readonly property real idleDimOpacity: 0.5
    /// How long Log out or Power off waits for the second click that confirms it. Not in
    /// the design.
    readonly property int sessionConfirmWindow: 3000
    /// How long after arming Log out, Restart or Power off a second press is ignored, so a
    /// double-click or a held key never confirms by itself. Not in the design.
    readonly property int sessionConfirmGuard: 400
    /// In a development session, how long after the shell quits on Log out its labwc is
    /// told to exit: time for the shell to let go of its Wayland connection first.
    readonly property int devLogOutDelay: 500

    // The volume pill (OSD), design/Launcher.dc.html: centred, above the bottom edge.
    /// Pill width.
    readonly property int osdWidth: 320
    /// Pill height.
    readonly property int osdHeight: 56
    /// Distance from the bottom of the screen to the pill.
    readonly property int osdBottom: 72
    /// Space inside the pill's rounded ends.
    readonly property int osdPaddingX: 20
    /// Gap between the icon, the bar and the value.
    readonly property int osdGap: 14
    /// The speaker icon.
    readonly property int osdIconSize: 20
    /// The level bar's thickness.
    readonly property int osdBarHeight: 6
    /// The level bar's corner radius.
    readonly property int osdBarRadius: 3
    /// The value's column, right-aligned ("100" fits).
    readonly property int osdValueWidth: 32
    /// How long the pill stays after the last change. Not in the design.
    readonly property int osdDuration: 1500

    // Volume: behaviour the design implies but doesn't number.
    /// One notch of a mouse wheel in Qt's wheel units (angleDelta, QWheelEvent docs).
    readonly property int wheelNotch: 120
    /// How much one scroll step on the volume icon changes the volume (5 %). The volume keys
    /// in labwc/rc.xml.in take it too, through scripts/gen-labwc.
    readonly property real volumeStep: 0.05

    // Notification cards (design/Popups.dc.html) and toasts (the notification in
    // design/Launcher.dc.html).
    /// Width of the notification history column.
    readonly property int notificationWidth: 400
    /// Width of a toast.
    readonly property int toastWidth: 380
    /// Space inside a card.
    readonly property int notificationPadding: 14
    /// App icon on a history card.
    readonly property int notificationIconSize: 40
    /// App icon on a toast.
    readonly property int toastIconSize: 36
    /// Gap between a history card's icon and its text.
    readonly property int notificationIconGap: 14
    /// Gap between a toast's icon and its text.
    readonly property int toastIconGap: 12
    /// Gap between the lines of a history card's text.
    readonly property int notificationTextGap: 4
    /// Gap between the lines of a toast's text.
    readonly property int toastTextGap: 2
    /// Line height of a card's body text, as a multiple of its size.
    readonly property real notificationBodyLineHeight: 1.45
    /// The most lines of body text a card shows.
    readonly property int notificationBodyLines: 4
    /// Extra space above a card's action buttons.
    readonly property int notificationActionsTop: 8
    /// Height of a card's action buttons.
    readonly property int notificationButtonHeight: 34
    /// Space left and right of a card button's label.
    readonly property int notificationButtonPaddingX: 14
    /// Height of a card's progress bar.
    readonly property int notificationProgressHeight: 4
    /// Gap between cards in a list, and between the history's header and its first card.
    readonly property int notificationListGap: 10
    /// Space left and right of the history's header.
    readonly property int notificationHeaderPaddingX: 4
    /// Space above and below the "Clear all" label.
    readonly property int notificationClearPaddingY: 6
    /// Space left and right of the "Clear all" label.
    readonly property int notificationClearPaddingX: 10
    /// Padding inside the notification history's panel, around its heading and cards (Phase
    /// 11a: the column gets a filled panel, so it reads over any window). Not in the design.
    readonly property int notificationHistoryPadding: 10

    // The clipboard popup. The design draws none; it takes the notification column's width
    // and heading (above), and these, chosen in Phase 4c and redrawn in Phase 11a as one
    // filled panel of two-line rows.
    /// Padding inside the clipboard panel, around its heading and rows.
    readonly property int clipboardPanelPadding: 8
    /// Space between the heading, the divider under it and the list.
    readonly property int clipboardPanelGap: 6
    /// A row's padding, left and right.
    readonly property int clipboardRowPaddingX: 10
    /// A row's height: the entry's text over its kind.
    readonly property int clipboardRowHeight: 48
    /// Size of a row's kind icon (text, link, image, data).
    readonly property int clipboardRowIconSize: 20
    /// Space between a row's icon and its text, and its text and the remove button.
    readonly property int clipboardRowIconGap: 12
    /// Space between a row's two lines.
    readonly property int clipboardRowLineGap: 2
    /// The most height the list takes, about seven rows; it scrolls past that.
    readonly property int clipboardListMaxHeight: 336

    // The apps' tray icons, at the top of quick settings (popups/TrayGrid.qml). Not in the
    // design; chosen in Phase 4d to match the bar's buttons.
    /// A tray icon's square cell, with the bar's hover tint.
    readonly property int trayCellSize: 28
    /// Space between cells.
    readonly property int trayCellGap: 4

    // Calendar popup (design/Popups.dc.html).
    /// Width of the calendar card.
    readonly property int calendarWidth: 340
    /// Space inside the calendar card.
    readonly property int calendarPadding: 20
    /// Gap between the notification history and the calendar card.
    readonly property int calendarColumnGap: 48
    /// Space above the date line, under the clock.
    readonly property int calendarDateTop: 6
    /// Space under the date line, above the month.
    readonly property int calendarDateBottom: 18
    /// Space under the month heading, above the weekday heads.
    readonly property int calendarMonthBottom: 6
    /// The previous and next month buttons.
    readonly property int calendarNavSize: 32
    /// The chevron inside a month button.
    readonly property int calendarNavIconSize: 14
    /// Gap between the two month buttons.
    readonly property int calendarNavGap: 2
    /// Height of the weekday heads row.
    readonly property int calendarHeadHeight: 28
    /// A day's circle; today's is filled.
    readonly property int calendarDaySize: 36
    /// Gap between the rows of days.
    readonly property int calendarRowGap: 2

    // Icons (design/Icons.dc.html).

    /// Grid of app, place and file icons; their drawings use this viewBox.
    readonly property int iconGrid: 40
    /// Grid of tray icons; their drawings use this viewBox.
    readonly property int trayIconGrid: 16

    // Screen-share picker (not in the design; built from the popup card and its buttons,
    // see docs/design-notes.md).

    /// Width of a share card.
    readonly property int shareCardWidth: 300
    /// How long, in seconds, the shell tries to write an answer into the picker script's pipe
    /// before giving up: the script may have stopped reading. Not in the design.
    readonly property int shareWriteTimeout: 5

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
    // The design's reduced-motion setting makes everything a fade of durationReducedMotion:
    // the motion tokens below follow reducedMotion, and the design's own numbers stay in the
    // ...Full tokens.

    /// Whether the user asked for reduced motion (config `motion.reduced`). Set by shell.qml
    /// from the Config service: the theme can't import services, which import it.
    property bool reducedMotion: false
    /// With reduced motion, everything becomes a fade of this length.
    readonly property int durationReducedMotion: 120

    /// Hover, press, focus ring.
    readonly property int durationInstantFull: 120
    /// Toggle knob and fill. The design's example value; see docs/design-notes.md.
    readonly property int durationToggleFull: 160
    /// Popups, tooltips, menus.
    readonly property int durationQuickFull: 200
    /// Notification slide-in. The design's example value; see docs/design-notes.md.
    readonly property int durationNotificationFull: 240
    /// Launcher open and close.
    readonly property int durationBaseFull: 280
    /// Minimise (compositor-side, not available on labwc; kept for reference).
    readonly property int durationMinimise: 320
    /// Workspace switch, lock and desktop transitions, clock digit roll.
    readonly property int durationSlowFull: 400
    /// How long a dragged window waits at a screen edge before labwc shows where it will
    /// snap (rc.xml.in's snapping overlay delay; labwc's own is 500 ms). Not in the design.
    readonly property int snapOverlayDelay: 200
    /// Exit animations run at this fraction of the entry duration.
    readonly property real exitFactorFull: 0.7
    /// Popups drop this far from their bar on entry.
    readonly property int motionPopupDropFull: 8
    /// Popups rise this far as they close (the "Popup from top bar" example's exit).
    readonly property int motionPopupLiftFull: 4
    /// Notifications slide in this far from the right.
    readonly property int motionNotificationSlideFull: 24
    /// Smallest scale used by entry animations.
    readonly property real motionScaleFromFull: 0.94
    /// Scale of a pressed dock button.
    readonly property real motionPressScaleFull: 0.92

    /// Hover, press, focus ring, as animated now.
    readonly property int durationInstant: root.reducedMotion ? root.durationReducedMotion : root.durationInstantFull
    /// Toggle fill, as animated now.
    readonly property int durationToggle: root.reducedMotion ? root.durationReducedMotion : root.durationToggleFull
    /// The toggle knob's slide: with reduced motion it doesn't travel, it jumps.
    readonly property int durationMove: root.reducedMotion ? 0 : root.durationToggleFull
    /// Popups, tooltips, menus, as animated now.
    readonly property int durationQuick: root.reducedMotion ? root.durationReducedMotion : root.durationQuickFull
    /// Notification entry, as animated now.
    readonly property int durationNotification: root.reducedMotion ? root.durationReducedMotion : root.durationNotificationFull
    /// Launcher open and close, as animated now.
    readonly property int durationBase: root.reducedMotion ? root.durationReducedMotion : root.durationBaseFull
    /// Slow transitions, as animated now.
    readonly property int durationSlow: root.reducedMotion ? root.durationReducedMotion : root.durationSlowFull
    /// Exit fraction, as animated now: reduced-motion fades take the same time both ways.
    readonly property real exitFactor: root.reducedMotion ? 1 : root.exitFactorFull
    /// Popup entry drop, as animated now.
    readonly property int motionPopupDrop: root.reducedMotion ? 0 : root.motionPopupDropFull
    /// Popup exit rise, as animated now.
    readonly property int motionPopupLift: root.reducedMotion ? 0 : root.motionPopupLiftFull
    /// Notification slide distance, as animated now.
    readonly property int motionNotificationSlide: root.reducedMotion ? 0 : root.motionNotificationSlideFull
    /// Entry scale start, as animated now.
    readonly property real motionScaleFrom: root.reducedMotion ? 1 : root.motionScaleFromFull
    /// Pressed dock button scale, as animated now.
    readonly property real motionPressScale: root.reducedMotion ? 1 : root.motionPressScaleFull
    /// Delay before a tooltip appears.
    readonly property int tooltipDelay: 500
    /// Entry easing, cubic-bezier(.2, .8, .2, 1), as an Easing.BezierSpline curve.
    readonly property list<real> easeEnter: [0.2, 0.8, 0.2, 1, 1, 1]
    /// Exit easing, cubic-bezier(.4, 0, 1, 1).
    readonly property list<real> easeExit: [0.4, 0, 1, 1, 1, 1]
    /// Movement easing, cubic-bezier(.4, 0, .2, 1).
    readonly property list<real> easeMove: [0.4, 0, 0.2, 1, 1, 1]

    // App themes (scripts/gen-themes). The cursor isn't in the design: Kiri keeps Breeze's,
    // the one Plasma uses, so the pointer looks the same in both sessions.

    /// The mouse pointer theme in the Kiri session. Not in the design.
    readonly property string cursorTheme: "breeze_cursors"
    /// The mouse pointer size, in pixels. Not in the design.
    readonly property int cursorSize: 24

    // Terminal colour scheme (design/Terminal.dc.html), used to generate app themes in Phase 7.

    /// Terminal background.
    readonly property color terminalBackground: root.dusk ? root.terminalBackgroundDusk : root.terminalBackgroundKiri
    /// terminalBackground in the Kiri theme.
    readonly property color terminalBackgroundKiri: "#E3DED0"
    /// terminalBackground in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color terminalBackgroundDusk: "#2A2823"
    /// Terminal foreground text.
    readonly property color terminalForeground: root.dusk ? root.terminalForegroundDusk : root.terminalForegroundKiri
    /// terminalForeground in the Kiri theme.
    readonly property color terminalForegroundKiri: "#2E2C28"
    /// terminalForeground in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color terminalForegroundDusk: "#E6E1D3"
    /// Terminal cursor.
    readonly property color terminalCursor: root.dusk ? root.terminalCursorDusk : root.terminalCursorKiri
    /// terminalCursor in the Kiri theme.
    readonly property color terminalCursorKiri: "#3B3934"
    /// terminalCursor in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color terminalCursorDusk: "#D9D3C1"
    /// Terminal selection background.
    readonly property color terminalSelection: root.dusk ? root.terminalSelectionDusk : root.terminalSelectionKiri
    /// terminalSelection in the Kiri theme.
    readonly property color terminalSelectionKiri: "#CFC8B3"
    /// terminalSelection in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property color terminalSelectionDusk: "#47433B"
    /// ANSI colours 0–7: black, red, green, yellow, blue, magenta, cyan, white.
    readonly property list<color> terminalNormal: root.dusk ? root.terminalNormalDusk : root.terminalNormalKiri
    /// terminalNormal in the Kiri theme.
    readonly property list<color> terminalNormalKiri: ["#2E2C28", "#A3302A", "#4F6A2E", "#765808", "#2F5A7A", "#7E3F6E", "#2C6B66", "#66625A"]
    /// terminalNormal in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property list<color> terminalNormalDusk: ["#4A463E", "#EF7A6F", "#A3B97F", "#D8B25A", "#86AECB", "#C997BC", "#84BDB5", "#CFC8B3"]
    /// ANSI colours 8–15, a step darker, meant for use with bold.
    readonly property list<color> terminalBright: root.dusk ? root.terminalBrightDusk : root.terminalBrightKiri
    /// terminalBright in the Kiri theme.
    readonly property list<color> terminalBrightKiri: ["#141414", "#8E2A24", "#425A26", "#634A07", "#264B66", "#6A345C", "#245955", "#3B3934"]
    /// terminalBright in the Dusk theme (not in the design; approved by the owner on 2026-12-07).
    readonly property list<color> terminalBrightDusk: ["#6F6A5D", "#F59A90", "#B9CC98", "#E6C677", "#A2C2DB", "#D9AFCF", "#A0CFC8", "#EDE8DB"]
}
