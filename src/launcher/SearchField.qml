import QtQuick
import qs.components
import qs.services
import qs.theme

// SearchField: the launcher's search box from design/Launcher.dc.html: a magnifier, the typed
// text, and "Type to search" while it's empty; a 2 px dark border while it has the keyboard.
// What's typed goes to the launcher service, which filters and ranks the apps. Enter starts
// the highlighted app, and Down moves the keyboard into the app grid.
Rectangle {
    id: root

    /// Emitted when Down is pressed: the keyboard moves into the app grid.
    signal downPressed

    /// Gives the field the keyboard.
    function focusField(): void {
        input.forceActiveFocus();
    }

    /// Adds `text` at the cursor and gives the field the keyboard, so typing anywhere in the
    /// launcher searches.
    function type(text: string): void {
        input.forceActiveFocus();
        input.insert(input.cursorPosition, text);
        Launcher.search(input.text);
    }

    /// Empties the field, without searching.
    function clear(): void {
        input.clear();
    }

    implicitHeight: Tokens.launcherSearchHeight
    radius: Tokens.radiusTile
    color: Tokens.panel
    border.width: input.activeFocus ? Tokens.launcherSearchFocusBorder : Tokens.borderWidth
    border.color: input.activeFocus ? Tokens.text : Tokens.border

    Icon {
        x: Tokens.launcherSearchIconInset
        y: Tokens.launcherSearchIconInset
        width: Tokens.launcherSearchIconSize
        height: Tokens.launcherSearchIconSize
        name: "search"
        color: Tokens.ink
        surface: Tokens.panel
    }

    Text {
        anchors.fill: input
        visible: input.text === ""
        text: qsTr("Type to search")
        verticalAlignment: Text.AlignVCenter
        color: Tokens.inkSoft
        font: input.font
    }

    TextInput {
        id: input

        x: Tokens.launcherSearchTextLeft
        width: root.width - Tokens.launcherSearchTextLeft - Tokens.launcherSearchTextRight
        height: root.height
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        activeFocusOnTab: true
        clip: true
        selectByMouse: true
        color: Tokens.text
        selectionColor: Tokens.ink
        selectedTextColor: Tokens.popup
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeBarClock
        Accessible.role: Accessible.EditableText
        Accessible.name: qsTr("Search apps")
        onTextEdited: Launcher.search(input.text)
        Keys.onDownPressed: root.downPressed()
        Keys.onReturnPressed: Launcher.launchHighlighted()
        Keys.onEnterPressed: Launcher.launchHighlighted()
    }
}
