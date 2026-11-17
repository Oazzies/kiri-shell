import QtQuick
import qs.theme

// Button: the text button from design/Controls.dc.html. Primary is the one main action,
// Secondary is outlined, Plain is low priority and Danger is only for actions that can't be
// undone. A disabled button of any kind is drawn as the design's disabled button: outlined,
// with grey text. It takes keyboard focus only through Tab, inside surfaces that already
// hold the keyboard (popups, the launcher, settings).
Rectangle {
    id: root

    /// The look of a button.
    enum Kind {
        Primary,
        Secondary,
        Plain,
        Danger
    }

    /// The label.
    property string text
    /// Which look the button has (Button.Primary, Secondary, Plain or Danger).
    property int kind: Button.Secondary
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse
    /// Space left and right of the label. Notification cards use a narrower one.
    property int paddingX: Tokens.buttonPaddingX
    /// The label's natural height, for buttons sized by padding rather than the control height.
    readonly property real labelHeight: label.implicitHeight

    readonly property bool outlined: !root.enabled || root.kind === Button.Secondary

    /// Emitted when the button is clicked, or activated with Enter or Space.
    signal clicked

    implicitHeight: Tokens.controlHeight
    implicitWidth: label.implicitWidth + 2 * root.paddingX
    radius: Tokens.radiusControl
    border.width: root.outlined ? Tokens.borderWidth : 0
    border.color: Tokens.border
    color: {
        if (!root.enabled)
            return Tokens.popup;
        switch (root.kind) {
        case Button.Primary:
            return Tokens.ink;
        case Button.Danger:
            return Tokens.dangerFill;
        case Button.Secondary:
            return root.hovered ? Tokens.hover : Tokens.popup;
        default:
            return root.hovered ? Tokens.hover : Tokens.hoverClear;
        }
    }
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.onPressAction: root.clicked()
    // A held key repeats: only its first press counts, so holding Enter on a button that
    // asks for a second press (Restart, Log out) can't answer for the user.
    Keys.onReturnPressed: event => {
        if (!event.isAutoRepeat)
            root.clicked();
    }
    Keys.onEnterPressed: event => {
        if (!event.isAutoRepeat)
            root.clicked();
    }
    Keys.onSpacePressed: event => {
        if (!event.isAutoRepeat)
            root.clicked();
    }

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: root.text
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBody
        font.weight: Tokens.fontWeightButton
        color: {
            if (!root.enabled)
                return Tokens.controlDisabledText;
            if (root.kind === Button.Primary)
                return Tokens.popup;
            if (root.kind === Button.Danger)
                return Tokens.onDanger;
            return Tokens.text;
        }
    }

    FocusRing {
        target: root
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
