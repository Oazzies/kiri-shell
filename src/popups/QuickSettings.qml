pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// QuickSettings: the panel the bar's ⋮ button opens (Phase 11a; the bar's volume, brightness,
// network, display and hidden-icons buttons became that one button), as design/Popups.dc.html
// draws it, with the apps' tray icons on top (TrayGrid, not in the design) when there are
// any: switches for the network, Bluetooth, Do Not Disturb and the night light; volume and brightness sliders; the power profile; and a footer with the user,
// the battery and the session buttons. Each part shows what its service reports and hides
// when that service has nothing (no Bluetooth adapter, no DDC monitor, no
// power-profiles-daemon, no battery). Log out and Power off ask once: the button turns into
// "Log out?" or "Power off?", and a second click within a few seconds does it.
PopupSurface {
    id: root

    /// Which session action waits for its confirming click: "logout", "poweroff" or "".
    property string armed: ""

    name: "quicksettings"
    // Monitor buttons change brightness too, so it's read again each time the panel opens.
    onShownChanged: {
        if (root.shown)
            Brightness.refresh();
        else
            root.armed = "";
    }
    Component.onCompleted: Brightness.refresh()

    Timer {
        id: disarm

        interval: Tokens.sessionConfirmWindow
        onTriggered: root.armed = ""
    }

    // Runs just after arming: a click then (the second of a double-click, landing on the
    // confirm button that took the icon's place) is ignored.
    Timer {
        id: guard

        interval: Tokens.sessionConfirmGuard
    }

    Rectangle {
        width: Tokens.quickSettingsWidth
        height: column.implicitHeight + 2 * Tokens.quickSettingsPadding
        color: Tokens.popup
        border.width: Tokens.borderWidth
        border.color: Tokens.border
        radius: Tokens.radiusPopup

        Column {
            id: column

            x: Tokens.quickSettingsPadding
            y: Tokens.quickSettingsPadding
            width: parent.width - 2 * Tokens.quickSettingsPadding
            spacing: Tokens.quickSettingsGap

            TrayGrid {
                width: column.width
                visible: Tray.available
                shown: root.shown
                onFinished: Popups.close()
            }

            Rectangle {
                width: column.width
                height: Tokens.borderWidth
                visible: Tray.available
                color: Tokens.wallpaper
            }

            Grid {
                id: tiles

                readonly property real tileWidth: (column.width - Tokens.tileGap) / 2

                width: column.width
                columns: 2
                spacing: Tokens.tileGap

                Tile {
                    width: tiles.tileWidth
                    visible: NetworkStatus.available
                    // Wi-Fi switches here; a wired connection or no device only shows its state.
                    interactive: NetworkStatus.device?.kind === "wifi"
                    available: NetworkStatus.canToggleWifi || NetworkStatus.device?.kind !== "wifi"
                    icon: "network"
                    title: NetworkStatus.tile.title
                    subtitle: NetworkStatus.tile.subtitle
                    active: NetworkStatus.connected
                    onClicked: NetworkStatus.toggleWifi()
                    details: true
                    onDetailsClicked: Settings.open("network")
                }

                Tile {
                    width: tiles.tileWidth
                    visible: BluetoothStatus.available
                    available: !BluetoothStatus.blocked
                    icon: "bluetooth"
                    title: qsTr("Bluetooth")
                    subtitle: BluetoothStatus.subtitle
                    active: BluetoothStatus.enabled
                    onClicked: BluetoothStatus.toggle()
                    details: true
                    onDetailsClicked: Settings.open("bluetooth")
                }

                Tile {
                    width: tiles.tileWidth
                    icon: "alerts"
                    title: qsTr("Do not disturb")
                    subtitle: Notifications.doNotDisturb ? qsTr("On") : qsTr("Off")
                    active: Notifications.doNotDisturb
                    onClicked: Notifications.setDoNotDisturb(!Notifications.doNotDisturb)
                    details: true
                    onDetailsClicked: Settings.open("notifications")
                }

                Tile {
                    width: tiles.tileWidth
                    icon: "night"
                    title: qsTr("Night light")
                    subtitle: NightLight.subtitle
                    active: NightLight.active
                    onClicked: NightLight.toggle()
                    details: true
                    onDetailsClicked: Settings.open("displays")
                }
            }

            Column {
                width: column.width
                spacing: Tokens.quickSettingsSliderGap
                visible: Audio.available || Brightness.available

                QuickSettingsSlider {
                    width: parent.width
                    visible: Audio.available
                    label: Audio.muted ? qsTr("Muted") : qsTr("Volume")
                    dimmed: Audio.muted
                    value: Math.min(1, Audio.volume)
                    onMoved: value => Audio.setVolume(value)
                }

                QuickSettingsSlider {
                    width: parent.width
                    visible: Brightness.available
                    label: qsTr("Brightness")
                    value: Brightness.level
                    onMoved: value => Brightness.setLevel(value)
                }
            }

            SegmentedControl {
                width: column.width
                visible: Power.profilesAvailable
                optionHeight: Tokens.quickSettingsSegmentHeight
                options: Power.profileNames
                currentIndex: Power.profileIndex
                Accessible.name: qsTr("Power profile")
                onActivated: index => Power.setProfile(index)
            }

            // The design's theme switch (Controls.dc.html) without Auto, which isn't designed.
            SegmentedControl {
                width: column.width
                optionHeight: Tokens.quickSettingsSegmentHeight
                options: [qsTr("Kiri"), qsTr("Dusk")]
                currentIndex: Appearance.dusk ? 1 : 0
                Accessible.name: qsTr("Theme")
                onActivated: index => Appearance.setDusk(index === 1)
            }

            // Not in the design (an owner's request, Phase 10b): the app icon style, drawn
            // as the theme switch above it.
            SegmentedControl {
                width: column.width
                optionHeight: Tokens.quickSettingsSegmentHeight
                options: [qsTr("Kiri icons"), qsTr("App icons")]
                currentIndex: AppIcons.kiriStyle ? 0 : 1
                Accessible.name: qsTr("App icon style")
                onActivated: index => AppIcons.setStyle(index === 0 ? "kiri" : "apps")
            }

            Item {
                width: column.width
                height: Tokens.borderWidth + Tokens.quickSettingsFooterPaddingTop + Tokens.quickSettingsFooterButtonSize

                Rectangle {
                    width: parent.width
                    height: Tokens.borderWidth
                    color: Tokens.wallpaper
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: buttons.left
                    anchors.rightMargin: Tokens.buttonGap
                    anchors.verticalCenter: buttons.verticalCenter
                    text: Power.hasBattery ? qsTr("%1 · battery %2%").arg(Session.userName).arg(Power.batteryPercent) : Session.userName
                    elide: Text.ElideRight
                    color: Tokens.text
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeBody
                }

                Row {
                    id: buttons

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: Tokens.quickSettingsFooterButtonGap

                    IconButton {
                        width: Tokens.quickSettingsFooterButtonSize
                        height: Tokens.quickSettingsFooterButtonSize
                        plain: true
                        iconSize: Tokens.quickSettingsFooterIconSize
                        icon: "lock"
                        label: qsTr("Lock")
                        onClicked: Lock.lock()
                    }

                    IconButton {
                        width: Tokens.quickSettingsFooterButtonSize
                        height: Tokens.quickSettingsFooterButtonSize
                        visible: root.armed !== "logout"
                        plain: true
                        iconSize: Tokens.quickSettingsFooterIconSize
                        icon: "logout"
                        label: qsTr("Log out")
                        available: Session.canLogOut
                        onClicked: {
                            root.armed = "logout";
                            disarm.restart();
                            guard.restart();
                        }
                    }

                    Button {
                        height: Tokens.quickSettingsFooterButtonSize
                        visible: root.armed === "logout"
                        kind: Button.Danger
                        text: qsTr("Log out?")
                        onClicked: {
                            if (!guard.running)
                                Session.logOut();
                        }
                    }

                    IconButton {
                        width: Tokens.quickSettingsFooterButtonSize
                        height: Tokens.quickSettingsFooterButtonSize
                        visible: root.armed !== "poweroff"
                        plain: true
                        iconSize: Tokens.quickSettingsFooterIconSize
                        icon: "power"
                        label: qsTr("Power off")
                        available: Session.canPowerOff
                        note: qsTr("only in the installed session")
                        onClicked: {
                            root.armed = "poweroff";
                            disarm.restart();
                            guard.restart();
                        }
                    }

                    Button {
                        height: Tokens.quickSettingsFooterButtonSize
                        visible: root.armed === "poweroff"
                        kind: Button.Danger
                        text: qsTr("Power off?")
                        onClicked: {
                            if (!guard.running)
                                Session.powerOff();
                        }
                    }
                }
            }
        }
    }
}
