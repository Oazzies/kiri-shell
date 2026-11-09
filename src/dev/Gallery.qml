import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.theme

// Gallery: a development-only window that shows every shared control, so they can be
// checked against design/Controls.dc.html before a real surface uses them. shell.qml creates
// it only when GREIGE_DEV_GALLERY=1 (scripts/dev --gallery); it never exists otherwise. It's
// an ordinary window, so it takes keyboard focus like an app and Tab walks the controls.
FloatingWindow {
    id: root

    property int theme: 0
    property bool nightLight: true
    property bool doNotDisturb: false
    property real volume: 0.6

    title: "Greige controls"
    color: Tokens.panel
    implicitWidth: card.implicitWidth + 2 * Tokens.cardPadding
    implicitHeight: card.implicitHeight + 2 * Tokens.cardPadding
    Component.onCompleted: console.info(Log.shell, "controls gallery opened")

    Rectangle {
        id: card

        x: Tokens.cardPadding
        y: Tokens.cardPadding
        implicitWidth: content.implicitWidth + 2 * Tokens.cardPadding
        implicitHeight: content.implicitHeight + 2 * Tokens.cardPadding
        color: Tokens.popup
        radius: Tokens.radiusPopup
        border.width: Tokens.borderWidth
        border.color: Tokens.border

        Column {
            id: content

            x: Tokens.cardPadding
            y: Tokens.cardPadding
            spacing: Tokens.cardGap

            Row {
                spacing: Tokens.buttonGap

                Button {
                    text: "Save"
                    kind: Button.Primary
                    onClicked: console.info(Log.shell, "gallery: Save clicked")
                }

                Button {
                    text: "Cancel"
                    kind: Button.Secondary
                }

                Button {
                    text: "Skip"
                    kind: Button.Plain
                }
            }

            Row {
                spacing: Tokens.buttonGap

                Button {
                    text: "Delete forever"
                    kind: Button.Danger
                }

                Button {
                    text: "Disabled"
                    enabled: false
                }

                IconButton {
                    id: iconButton

                    icon: "display"
                    label: "Display settings"

                    Tooltip {
                        target: iconButton
                        text: iconButton.label
                        shown: iconButton.hovered
                    }
                }

                Button {
                    id: menuButton

                    text: "Open menu"
                    onClicked: menu.open(menuButton, 0, menuButton.height)

                    Menu {
                        id: menu

                        items: [
                            {
                                "text": "Open",
                                "shortcut": "Enter"
                            },
                            {
                                "text": "Rename",
                                "shortcut": "F2"
                            },
                            {
                                "text": "Copy path",
                                "shortcut": "Ctrl+Alt+C"
                            },
                            {
                                "separator": true
                            },
                            {
                                "text": "Move to trash",
                                "shortcut": "Del",
                                "destructive": true
                            }
                        ]
                        onTriggered: index => console.info(Log.shell, "gallery: menu chose " + index)
                    }
                }

                Button {
                    id: trayMenuButton

                    /// True while the tray-style menu shows its submenu.
                    property bool inner: false

                    text: "Tray menu"
                    onClicked: {
                        trayMenuButton.inner = false;
                        trayMenu.open(trayMenuButton, 0, trayMenuButton.height);
                    }

                    // A menu like a tray app's: marks, a disabled entry and a submenu that
                    // replaces the entries in place.
                    Menu {
                        id: trayMenu

                        items: trayMenuButton.inner ? [
                            {
                                "text": "Back",
                                "back": true
                            },
                            {
                                "text": "Inner one"
                            },
                            {
                                "text": "Inner two",
                                "check": "radio",
                                "checked": true
                            },
                            {
                                "text": "Inner three",
                                "check": "radio"
                            }
                        ] : [
                            {
                                "text": "Open the app"
                            },
                            {
                                "text": "Start with the session",
                                "check": "checkbox",
                                "checked": true
                            },
                            {
                                "text": "Show in the dock",
                                "check": "checkbox"
                            },
                            {
                                "text": "Not now",
                                "disabled": true
                            },
                            {
                                "separator": true
                            },
                            {
                                "text": "More",
                                "submenu": true
                            },
                            {
                                "text": "Quit"
                            }
                        ]
                        onSubmenuRequested: trayMenuButton.inner = true
                        onBackRequested: trayMenuButton.inner = false
                        onTriggered: index => console.info(Log.shell, "gallery: tray menu chose " + index)
                    }
                }
            }

            SegmentedControl {
                width: content.width
                options: ["Greige", "Dusk", "Auto"]
                currentIndex: root.theme
                onActivated: index => root.theme = index
            }

            Row {
                spacing: Tokens.cardGap

                Toggle {
                    label: "Night light"
                    checked: root.nightLight
                    onToggled: checked => root.nightLight = checked
                }

                Toggle {
                    label: "Do not disturb"
                    checked: root.doNotDisturb
                    onToggled: checked => root.doNotDisturb = checked
                }

                Toggle {
                    id: disabledToggle

                    label: "Disabled"
                    enabled: false

                    // Always shown (after the delay), so its look can be checked without a pointer.
                    Tooltip {
                        target: disabledToggle
                        text: "Tooltip · 500 ms delay"
                        shown: true
                        edge: Edges.Right
                    }
                }
            }

            Slider {
                width: content.width
                label: "Volume"
                value: root.volume
                onMoved: value => root.volume = value
            }

            Row {
                spacing: Tokens.cardGap

                Repeater {
                    model: ["settings", "monitor", "mixer", "games", "files", "terminal", "notes", "browser", "code", "music", "screenshot", "night"]

                    delegate: Icon {
                        required property string modelData

                        width: Tokens.dockIconSize
                        height: Tokens.dockIconSize
                        name: modelData
                        surface: Tokens.popup
                    }
                }
            }

            Row {
                spacing: Tokens.cardGap

                Repeater {
                    model: ["network", "volume", "brightness", "clipboard", "alerts", "lock", "updates", "display", "showDesktop", "clockChevrons", "dropdown"]

                    delegate: Icon {
                        required property string modelData

                        width: Tokens.barIconSize
                        height: Tokens.barIconSize
                        name: modelData
                        surface: Tokens.popup
                    }
                }
            }
        }
    }
}
