pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.services
import qs.theme

// StatusArea: the right side of the top bar, as in design/Main.dc.html: network traffic, the
// system metrics (Phase 11a, not in the design: CPU, RAM, GPU and storage, as bar.metrics
// asks; each hides when its source is missing), clipboard, updates, volume, brightness, network, display, the hidden-icons arrow, a
// separator and show desktop. Traffic shows the network device's upload and download. The
// clipboard opens its history; the updates icon shows only while updates are pending.
// Volume, brightness, network and display open quick settings; brightness shows only when a
// monitor answers DDC/CI, network only with NetworkManager. The hidden-icons arrow shows
// while some app has a tray icon, and opens them.
Row {
    id: root

    /// The screen this bar is on; popups open there.
    required property ShellScreen screen

    /// Opens or closes popup `name` under `button`.
    function openPopup(name: string, button: Item): void {
        Popups.toggle(name, root.screen, button.mapToItem(null, button.width / 2, 0).x);
    }

    spacing: Tokens.barButtonGap

    BarButton {
        id: traffic

        label: Traffic.available ? qsTr("Network traffic: %1 down, %2 up").arg(Traffic.downText).arg(Traffic.upText) : qsTr("Network traffic")
        available: Traffic.available
        spacing: Tokens.barTrafficGap
        paddingRight: Tokens.barTrafficPaddingRight

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barTrafficIconWidth
            height: Tokens.barTrafficIconHeight
            name: "traffic"
            color: traffic.foreground
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            // As wide as the widest figure, so the icons to the right don't shift as the
            // figures change.
            width: Math.max(implicitWidth, widest.width)
            // Up on top and down below, as the icon's arrows point.
            text: Traffic.upText + "\n" + Traffic.downText
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.barTrafficFontSize
            // CSS line-height 1: each line exactly one font size high.
            lineHeightMode: Text.FixedHeight
            lineHeight: Tokens.barTrafficFontSize
            color: traffic.foreground

            TextMetrics {
                id: widest

                // The widest figure there is: three digits and the widest unit.
                text: "888 Mb/s"
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.barTrafficFontSize
            }
        }
    }

    BarButton {
        id: metrics

        visible: SystemStats.cpuAvailable || SystemStats.ramAvailable || SystemStats.gpuAvailable || SystemStats.diskAvailable
        label: SystemStats.summary
        spacing: Tokens.barMetricsGap

        BarMetric {
            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStats.cpuAvailable
            name: qsTr("CPU")
            value: SystemStats.cpuText
            color: metrics.foreground
        }

        BarMetric {
            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStats.ramAvailable
            name: qsTr("RAM")
            value: SystemStats.ramText
            color: metrics.foreground
        }

        BarMetric {
            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStats.gpuAvailable
            name: qsTr("GPU")
            value: SystemStats.gpuText
            color: metrics.foreground
        }

        BarMetric {
            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStats.diskAvailable
            name: qsTr("Disk")
            value: SystemStats.diskText
            color: metrics.foreground
        }
    }

    BarButton {
        id: clipboard

        label: Clipboard.available ? qsTr("Clipboard") : qsTr("Clipboard history unavailable")
        available: Clipboard.available
        onClicked: root.openPopup("clipboard", clipboard)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "clipboard"
            color: clipboard.foreground
            surface: clipboard.surface
        }
    }

    BarButton {
        id: updates

        // Shown only while updates are pending; a click shows the updates card again.
        visible: Updates.available
        label: Updates.title
        onClicked: Updates.showCard()

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "updates"
            color: updates.foreground
            surface: updates.surface
        }
    }

    // Volume, brightness, network and display open quick settings. The wheel over the
    // volume icon changes the volume.
    BarButton {
        id: volume

        label: !Audio.available ? qsTr("No sound output") : Audio.muted ? qsTr("Muted") : qsTr("Volume %1%").arg(Audio.percent)
        onClicked: root.openPopup("quicksettings", volume)
        onScrolled: steps => Audio.step(steps)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: Audio.available && !Audio.muted ? "volume" : "volumeMuted"
            color: volume.foreground
            surface: volume.surface
        }
    }

    BarButton {
        id: brightness

        visible: Brightness.available
        label: qsTr("Brightness %1%").arg(Brightness.percent)
        onClicked: root.openPopup("quicksettings", brightness)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "brightness"
            color: brightness.foreground
            surface: brightness.surface
        }
    }

    BarButton {
        id: network

        visible: NetworkStatus.available
        label: NetworkStatus.tile.title + " · " + NetworkStatus.tile.subtitle
        onClicked: root.openPopup("quicksettings", network)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "network"
            // Greyed while there's no connection.
            color: NetworkStatus.connected ? network.foreground : Tokens.controlDisabledText
            surface: network.surface
        }
    }

    BarButton {
        id: display

        label: qsTr("Display configuration")
        onClicked: root.openPopup("quicksettings", display)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "display"
            color: display.foreground
            surface: display.surface
        }
    }

    BarButton {
        id: hiddenIcons

        // Shown only while some app has a tray icon; they all live in the popup.
        visible: Tray.available
        label: qsTr("Show hidden icons")
        onClicked: root.openPopup("tray", hiddenIcons)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barDropdownIconSize
            height: Tokens.barDropdownIconSize
            name: "dropdown"
            color: hiddenIcons.foreground
        }
    }

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.borderWidth + 2 * Tokens.barSeparatorMarginX
        height: Tokens.barSeparatorHeight

        Rectangle {
            anchors.centerIn: parent
            width: Tokens.borderWidth
            height: parent.height
            color: Tokens.border
        }
    }

    BarButton {
        id: showDesktop

        label: Windows.desktopShown ? qsTr("Bring windows back") : qsTr("Show desktop")
        onClicked: Windows.toggleDesktop()

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.barIconSize
            height: Tokens.barIconSize
            name: "showDesktop"
            color: showDesktop.foreground
        }
    }
}
