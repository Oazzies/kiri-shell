import QtQuick
import qs.components
import qs.services
import qs.theme

// SearchField: the launcher's search box from design/Launcher.dc.html: a magnifier, the typed
// text, and "Type to search" while it's empty; a 2 px dark border and the text cursor while
// typing goes here, which is also while the app grid has the keyboard and passes the typing
// on (Phase 11a: the keys start on the apps). What's typed goes to the launcher service,
// which filters and ranks the apps. Enter starts the highlighted app, and Down moves the
// keyboard into the app grid.
Rectangle {
    id: root

    /// True while another part of the launcher passes its typing here: the field looks as
    /// if it had the keyboard.
    property bool receiving: false
    /// Internal: typing goes here, from the keyboard or passed on.
    readonly property bool typing: input.activeFocus || root.receiving

    /// Emitted when Down is pressed: the keyboard moves into the app grid.
    signal downPressed

    /// Gives the field the keyboard.
    function focusField(): void {
        input.forceActiveFocus();
    }

    /// Adds `text` at the cursor, in place of any selection, and searches; the keyboard stays
    /// where it is.
    function type(text: string): void {
        if (input.selectedText !== "")
            input.remove(input.selectionStart, input.selectionEnd);
        input.insert(input.cursorPosition, text);
        Launcher.search(input.text);
    }

    /// Deletes the selection or the character before the cursor, as Backspace in the field
    /// does, and searches.
    function erase(): void {
        if (input.selectedText !== "")
            input.remove(input.selectionStart, input.selectionEnd);
        else if (input.cursorPosition > 0)
            input.remove(input.cursorPosition - 1, input.cursorPosition);
        Launcher.search(input.text);
    }

    /// Selects all the field holds, as Ctrl+A in the field does: the next typing replaces it.
    function selectAll(): void {
        input.selectAll();
    }

    /// Pastes the clipboard at the cursor, as Ctrl+V in the field does, and searches.
    function paste(): void {
        input.paste();
        Launcher.search(input.text);
    }

    /// Empties the field, without searching.
    function clear(): void {
        input.clear();
    }

    implicitHeight: Tokens.launcherSearchHeight
    radius: Tokens.radiusTile
    color: Tokens.panel
    border.width: root.typing ? Tokens.launcherSearchFocusBorder : Tokens.borderWidth
    border.color: root.typing ? Tokens.text : Tokens.border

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

    // The cursor shows while typing is passed on here too. Held through the field's own
    // focus as well: bound to `receiving` alone, the binding let go just after the field
    // took the keyboard from the grid and put back the hidden cursor it had saved.
    Binding {
        target: input
        property: "cursorVisible"
        value: true
        when: root.typing
    }
}
