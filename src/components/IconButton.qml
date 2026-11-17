import QtQuick
import qs.theme

// IconButton: the square outlined button from design/Controls.dc.html, holding one icon of
// Kiri's set. Used where a toolbar or popup needs an action without a label; its name for
// screen readers and its tooltip come from `label`. The plain look has no border and only
// shows its background on hover, as the calendar's month buttons in design/Popups.dc.html.
// An action that can't run here is `available: false` rather than disabled: it greys out and
// ignores clicks, but still shows its tooltip, which says why (`note`). Qt passes a disabled
// item's state to its children, so a disabled button couldn't see the pointer at all.
Rectangle {
    id: root

    /// Name of the icon in theme/IconData.js.
    property string icon
    /// What the button does, for screen readers.
    property string label
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse
    /// True for the plain look: no border, a background only on hover.
    property bool plain: false
    /// Size of the icon inside.
    property int iconSize: Tokens.controlIconSize
    /// Whether the action can run; when false the button greys out and ignores clicks.
    property bool available: true
    /// Why the action can't run, added to the tooltip while it's unavailable.
    property string note
    /// Internal: whether clicks and keys do anything.
    readonly property bool active: root.enabled && root.available

    /// Emitted when the button is clicked, or activated with Enter or Space.
    signal clicked

    implicitWidth: Tokens.controlHeight
    implicitHeight: Tokens.controlHeight
    radius: Tokens.radiusControl
    border.width: root.plain ? 0 : Tokens.borderWidth
    border.color: Tokens.border
    color: {
        if (root.plain)
            return root.hovered && root.active ? Tokens.hoverOnPopup : Tokens.hoverClear;
        return root.hovered && root.active ? Tokens.hover : Tokens.popup;
    }
    activeFocusOnTab: root.active
    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.onPressAction: root.press()
    // A held key repeats: only its first press counts (see Button.qml).
    Keys.onReturnPressed: event => {
        if (!event.isAutoRepeat)
            root.press();
    }
    Keys.onEnterPressed: event => {
        if (!event.isAutoRepeat)
            root.press();
    }
    Keys.onSpacePressed: event => {
        if (!event.isAutoRepeat)
            root.press();
    }

    // Emits clicked() if the action can run.
    function press(): void {
        if (root.active)
            root.clicked();
    }

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Icon {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        name: root.icon
        color: root.active ? Tokens.ink : Tokens.controlDisabledText
        // The colour behind the icon as it shows over a popup, mid-fade included.
        surface: Qt.tint(Tokens.popup, root.color)
    }

    FocusRing {
        target: root
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.active ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.press()
    }

    Tooltip {
        target: root
        text: root.available || root.note === "" ? root.label : root.label + " · " + root.note
        shown: root.hovered
    }
}
