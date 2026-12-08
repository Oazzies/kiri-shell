pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.theme

// AppGrid: the launcher's apps, four to a row (design/Launcher.dc.html), or "No apps match"
// when nothing does. A GridView, so only the tiles on screen exist and they're reused while
// scrolling. It has the keyboard when the launcher opens (Phase 11a): the arrows move the
// highlight, Enter starts the highlighted app, and Up from the top row goes to the search
// field. Typing, Backspace, Ctrl+A and Ctrl+V are passed on to the search field, while the
// keyboard stays here, so the arrows work straight after typing.
Item {
    id: root

    /// Emitted when Up is pressed on the top row: the keyboard goes back to the search field.
    signal leftTop
    /// Emitted when a character is typed on the grid; the search field takes it.
    signal typed(string text)
    /// Emitted when Backspace is pressed on the grid; the search field deletes.
    signal erased
    /// Emitted when Ctrl+V is pressed on the grid; the search field pastes.
    signal pasted
    /// Emitted when Ctrl+A is pressed on the grid; the search field selects all it holds.
    signal selectedAll

    /// True while the grid has the keyboard.
    readonly property bool hasKeys: grid.activeFocus

    /// Gives the grid the keyboard.
    function focusGrid(): void {
        grid.forceActiveFocus();
    }

    GridView {
        id: grid

        /// Internal: room around the tiles for the focus ring, which the clip would cut off.
        readonly property int ring: Tokens.focusOffset + Tokens.focusWidth

        // The view reaches `ring` into the padding on every side, and its margins put the
        // tiles back where the design has them.
        x: Tokens.launcherGridPadding - grid.ring
        y: Tokens.launcherGridPadding - grid.ring
        // One gap wider than the space between the paddings: each cell holds a tile and the
        // gap after it, so the last column's gap falls in the right padding.
        width: root.width - 2 * Tokens.launcherGridPadding + Tokens.launcherGridGap + 2 * grid.ring
        height: root.height - 2 * Tokens.launcherGridPadding + 2 * grid.ring
        leftMargin: grid.ring
        rightMargin: grid.ring
        topMargin: grid.ring
        bottomMargin: grid.ring
        cellWidth: (grid.width - 2 * grid.ring) / Tokens.launcherGridColumns
        cellHeight: Tokens.launcherTileHeight + Tokens.launcherGridGap
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        activeFocusOnTab: true
        Accessible.role: Accessible.List
        Accessible.name: qsTr("Apps")
        model: Launcher.results
        onActiveFocusChanged: {
            if (grid.activeFocus && Launcher.highlighted < 0)
                Launcher.highlight(0);
        }
        Keys.onLeftPressed: Launcher.move(-1)
        Keys.onRightPressed: Launcher.move(1)
        Keys.onDownPressed: Launcher.move(Tokens.launcherGridColumns)
        Keys.onUpPressed: {
            if (Launcher.highlighted < Tokens.launcherGridColumns)
                root.leftTop();
            else
                Launcher.move(-Tokens.launcherGridColumns);
        }
        Keys.onReturnPressed: Launcher.launchHighlighted()
        Keys.onEnterPressed: Launcher.launchHighlighted()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace) {
                root.erased();
                event.accepted = true;
                return;
            }
            if (event.matches(StandardKey.Paste)) {
                root.pasted();
                event.accepted = true;
                return;
            }
            if (event.matches(StandardKey.SelectAll)) {
                root.selectedAll();
                event.accepted = true;
                return;
            }
            // Printable text without Ctrl or Alt: no control characters (Escape, Delete),
            // which keep their own meaning.
            const printable = /^[^\x00-\x1f\x7f]+$/.test(event.text);
            event.accepted = printable && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier));
            if (event.accepted)
                root.typed(event.text);
        }

        delegate: AppTile {
            id: tile

            width: grid.cellWidth - Tokens.launcherGridGap
            height: Tokens.launcherTileHeight
            highlighted: tile.index === Launcher.highlighted
            ringed: tile.highlighted && grid.activeFocus
        }
    }

    Connections {
        // Keeps the highlighted app in view as the arrow keys move.
        function onHighlightedChanged() {
            if (Launcher.highlighted >= 0)
                grid.positionViewAtIndex(Launcher.highlighted, GridView.Contain);
        }

        target: Launcher
    }

    Text {
        x: Tokens.launcherGridPadding + Tokens.launcherEmptyLeft
        y: Tokens.launcherGridPadding + Tokens.launcherEmptyTop
        width: root.width - 2 * x
        visible: grid.count === 0
        text: Launcher.query.trim() !== "" ? qsTr("No apps match “%1”.").arg(Launcher.query) : qsTr("No apps in this category.")
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Tokens.inkSoft
        font.family: Tokens.fontUi
        font.pixelSize: Tokens.fontSizeTitle
    }
}
