pragma ComponentBehavior: Bound

import QtQuick
import qs.theme

// Choice: a dropdown: a secondary button showing the chosen option, with the design's
// dropdown chevron, that opens a Kiri menu of the options with a radio mark on the chosen
// one (Phase 11b, for the Settings window; not in the design, built from its button and
// menu). Like the other controls it only shows `currentIndex`; choosing emits `activated`
// and the owner decides.
Rectangle {
    id: root

    /// The options, in order.
    property list<string> options
    /// The chosen option's index, or -1 for none (the button then shows `placeholder`).
    property int currentIndex: -1
    /// Shown when no option is chosen.
    property string placeholder
    /// What the choice is about, for screen readers ("Dim after").
    property string label
    /// True while the pointer is over the button.
    readonly property bool hovered: mouse.containsMouse

    /// Emitted with the index of the option chosen from the menu.
    signal activated(int index)

    implicitHeight: Tokens.controlHeight
    implicitWidth: Tokens.settingsChoiceWidth
    radius: Tokens.radiusControl
    border.width: Tokens.borderWidth
    border.color: Tokens.border
    color: root.enabled && (root.hovered || menu.opened) ? Tokens.hover : Tokens.popup
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.ComboBox
    Accessible.name: root.label
    Accessible.description: shown.text
    Accessible.onPressAction: root.openMenu()
    Keys.onReturnPressed: root.openMenu()
    Keys.onEnterPressed: root.openMenu()
    Keys.onSpacePressed: root.openMenu()

    /// Opens the menu of options under the button.
    function openMenu(): void {
        menu.open(root, 0, root.height);
    }

    Behavior on color {
        ColorAnimation {
            duration: Tokens.durationInstant
        }
    }

    Text {
        id: shown

        x: Tokens.buttonPaddingX
        width: root.width - 2 * Tokens.buttonPaddingX - Tokens.controlIconSize - Tokens.buttonGap
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentIndex >= 0 && root.currentIndex < root.options.length ? root.options[root.currentIndex] : root.placeholder
        elide: Text.ElideRight
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBody
        font.weight: Tokens.fontWeightButton
        color: root.enabled ? Tokens.text : Tokens.controlDisabledText
    }

    Icon {
        anchors.right: parent.right
        anchors.rightMargin: Tokens.buttonPaddingX
        anchors.verticalCenter: parent.verticalCenter
        width: Tokens.controlIconSize
        height: Tokens.controlIconSize
        name: "dropdown"
        color: root.enabled ? Tokens.ink : Tokens.controlDisabledText
        surface: root.color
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
        onClicked: {
            if (!menu.dismissedBy(root))
                root.openMenu();
        }
    }

    Menu {
        id: menu

        items: root.options.map((option, index) => ({
                    "text": option,
                    "check": "radio",
                    "checked": index === root.currentIndex
                }))
        onTriggered: index => root.activated(index)
    }
}
