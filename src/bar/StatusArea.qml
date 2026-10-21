pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.theme

// StatusArea: the right side of the top bar, as in design/Main.dc.html: network traffic,
// clipboard, updates, volume, network, display, the hidden-icons arrow, a separator and show
// desktop. The status widgets get their services in Phase 4; until then they're drawn greyed
// out and say so in their tooltip. Brightness is left out: there is no backend for external
// monitors (Phase 0 discovery). Show desktop works now.
Row {
    id: root

    spacing: Tokens.barButtonGap

    BarButton {
        id: traffic

        label: qsTr("Network traffic")
        available: false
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
            // Down and up, one per line. No reading yet: dashes instead of made-up numbers.
            text: qsTr("– b/s") + "\n" + qsTr("– b/s")
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.barTrafficFontSize
            // CSS line-height 1: each line exactly one font size high.
            lineHeightMode: Text.FixedHeight
            lineHeight: Tokens.barTrafficFontSize
            color: traffic.foreground
        }
    }

    Repeater {
        model: [
            {
                "icon": "clipboard",
                "label": qsTr("Clipboard")
            },
            {
                "icon": "updates",
                "label": qsTr("Updates")
            },
            {
                "icon": "volume",
                "label": qsTr("Volume")
            },
            {
                "icon": "network",
                "label": qsTr("Network")
            },
            {
                "icon": "display",
                "label": qsTr("Display configuration")
            }
        ]

        delegate: BarButton {
            id: widget

            required property var modelData

            label: widget.modelData.label
            available: false

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: Tokens.barIconSize
                height: Tokens.barIconSize
                name: widget.modelData.icon
                color: widget.foreground
                surface: widget.surface
            }
        }
    }

    BarButton {
        id: hiddenIcons

        label: qsTr("Show hidden icons")
        available: false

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
