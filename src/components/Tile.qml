import QtQuick
import qs.theme

// Tile: a quick settings switch from design/Popups.dc.html: an icon, a title and a line of
// state under it. On, it's filled ink with light text; off, it's outlined and its state line
// is softer. A click asks the owner to switch it; the owner's service decides, so the tile
// only shows what the service reports. With `details` on, a ">" at its right edge opens more
// (the Settings page, Phase 11b); it works even while the switch itself can't.
Rectangle {
    id: root

    /// The icon's name in Kiri's set.
    property string icon
    /// What the tile switches, such as "Bluetooth".
    property string title
    /// The state under the title, such as "2 connected".
    property string subtitle
    /// True while what the tile switches is on.
    property bool active: false
    /// False makes the tile show state only: no hover, no clicks, not greyed. For a state
    /// with nothing to switch here, such as a wired connection.
    property bool interactive: true
    /// True while the pointer is over the tile.
    readonly property bool hovered: mouse.containsMouse
    /// The text colour: light on ink when on, grey when the switch can't be used.
    readonly property color textColor: !root.usable ? Tokens.controlDisabledText : root.active ? Tokens.popup : Tokens.text

    /// False greys the switch out, as `enabled` would, but leaves the ">" working: the
    /// Settings page matters most when the switch can't be used (a blocked radio).
    property bool available: true
    /// Internal: whether the switch can be used.
    readonly property bool usable: root.enabled && root.available
    /// Whether the tile shows a ">" that asks for more (detailsClicked).
    property bool details: false

    /// Emitted when the tile is clicked, or activated with Enter or Space.
    signal clicked
    /// Emitted when the ">" is clicked, or activated with Enter or Space.
    signal detailsClicked

    implicitHeight: Tokens.tileHeight
    radius: Tokens.radiusTile
    color: root.active ? Tokens.ink : root.hovered && root.usable && root.interactive ? Tokens.hoverOnPopup : Tokens.popup
    border.width: root.active ? 0 : Tokens.borderWidth
    border.color: Tokens.border
    activeFocusOnTab: root.usable && root.interactive
    Accessible.role: root.interactive ? Accessible.Button : Accessible.StaticText
    Accessible.name: root.title
    Accessible.description: root.subtitle
    Accessible.checkable: true
    Accessible.checked: root.active
    Accessible.onPressAction: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Row {
        x: Tokens.tilePaddingX
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.tileContentGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.tileIconSize
            height: Tokens.tileIconSize
            name: root.icon
            color: root.active ? Tokens.popup : root.usable ? Tokens.ink : Tokens.controlDisabledText
            surface: root.color
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: root.width - 2 * Tokens.tilePaddingX - Tokens.tileIconSize - Tokens.tileContentGap - (root.details ? Tokens.tileDetailsWidth - Tokens.tilePaddingX : 0)

            Text {
                width: parent.width
                text: root.title
                elide: Text.ElideRight
                color: root.textColor
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.fontSizeTitle
                font.weight: Tokens.fontWeightEmphasis
            }

            Text {
                width: parent.width
                text: root.subtitle
                elide: Text.ElideRight
                color: root.active || !root.usable ? root.textColor : Tokens.inkSoft
                font.family: Tokens.fontUi
                font.pixelSize: Tokens.fontSizeCaption
            }
        }
    }

    FocusRing {
        target: root
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.usable && root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // After the tile's own MouseArea, so it takes the clicks on its part of the tile.
    Item {
        id: detailsButton

        anchors.right: parent.right
        width: Tokens.tileDetailsWidth
        height: root.height
        visible: root.details
        activeFocusOnTab: root.details
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("%1 settings").arg(root.title)
        Accessible.onPressAction: root.detailsClicked()
        Keys.onReturnPressed: root.detailsClicked()
        Keys.onEnterPressed: root.detailsClicked()
        Keys.onSpacePressed: root.detailsClicked()

        Icon {
            anchors.centerIn: parent
            width: Tokens.tileDetailsIconSize
            height: Tokens.tileDetailsIconSize
            name: "chevronRight"
            color: root.active ? Tokens.popup : Tokens.ink
            surface: root.color
        }

        FocusRing {
            target: detailsButton
        }

        MouseArea {
            id: detailsMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.detailsClicked()
        }
    }
}
