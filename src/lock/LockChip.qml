import QtQuick
import qs.components
import qs.theme

// LockChip: one of the lock screen's chips from design/Lock.dc.html: a 40 px high pill in the
// panel colour holding an icon, a label, or both. An action that can't run here (Sleep,
// Restart, Shut down outside the installed session) is greyed out and ignores clicks. A
// chip with no action (the battery) is only information. An armed Restart or Shut down
// turns red and asks "Restart?" (red is for warnings).
Rectangle {
    id: root

    /// Name of the icon in theme/IconData.js, or "" for none.
    property string icon
    /// The icon's width; its height is Tokens.lockChipIconSize.
    property int iconWidth: Tokens.lockChipIconSize
    /// The text shown, or "" for an icon-only chip, which is square.
    property string text
    /// What the chip does, for screen readers.
    property string label
    /// Whether the chip does something when clicked.
    property bool interactive: true
    /// Whether its action can run; when false the chip greys out.
    property bool available: true
    /// Whether the chip waits for a confirming press: red, with its text.
    property bool danger: false
    /// True while the pointer is over the chip.
    readonly property bool hovered: mouse.containsMouse
    /// Internal: whether clicks and keys do anything.
    readonly property bool active: root.interactive && root.available

    /// Emitted when the chip is clicked, or activated with Enter or Space.
    signal clicked

    // Emits clicked() if the chip's action can run. A held key counts once.
    function press(event: KeyEvent): void {
        if (root.active && !(event?.isAutoRepeat ?? false))
            root.clicked();
    }

    implicitHeight: Tokens.lockChipHeight
    implicitWidth: root.text === "" ? Tokens.lockChipHeight : row.implicitWidth + 2 * Tokens.lockChipPaddingX
    radius: Tokens.radiusTile
    color: root.danger ? Tokens.dangerFill : root.hovered && root.active ? Tokens.hover : Tokens.panel
    border.width: Tokens.borderWidth
    border.color: root.danger ? Tokens.dangerFill : Tokens.border
    activeFocusOnTab: root.active
    Accessible.role: root.interactive ? Accessible.Button : Accessible.StaticText
    Accessible.name: root.label !== "" ? root.label : root.text
    Accessible.onPressAction: root.press(null)
    Keys.onReturnPressed: event => root.press(event)
    Keys.onEnterPressed: event => root.press(event)
    Keys.onSpacePressed: event => root.press(event)

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.lockChipIconGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== "" && !root.danger
            width: root.iconWidth
            height: Tokens.lockChipIconSize
            name: root.icon
            color: root.available ? Tokens.text : Tokens.controlDisabledText
            surface: root.color
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            textFormat: Text.PlainText
            color: root.danger ? Tokens.onDanger : root.available ? Tokens.text : Tokens.controlDisabledText
            font.family: Tokens.fontUi
            font.pixelSize: Tokens.fontSizeBody
        }
    }

    FocusRing {
        target: root
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: root.active ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.press(null)
    }
}
