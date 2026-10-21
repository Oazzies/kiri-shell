pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.theme

// Menu: the context menu from design/Controls.dc.html. It opens at a point inside an item
// (usually where the user right-clicked) and drops in like the design's popups. Up/Down
// move, Enter chooses and Escape closes; a click outside closes it (the compositor dismisses
// a popup that grabs). Its window exists only while it's open.
//
// Qt sends the app's key events to an open popup, but the popup window never becomes active,
// so `focus: true` alone gives no item the keys: the menu forces focus onto itself when it
// opens. Keys reach the shell only while the compositor gives it the keyboard, so a menu on a
// surface that takes none (the dock) is pointer-only (backlog B-013).
Item {
    id: root

    /// The entries, in order. Each is a plain object: { text, shortcut, destructive,
    /// separator }. Only text is required; { separator: true } draws a separator. A var
    /// because the entries are plain JS objects.
    property var items: []
    /// True while the menu is open.
    readonly property bool opened: loader.active
    /// Index of the highlighted entry, or -1.
    property int current: -1

    /// The item the menu was opened in; set by open().
    property Item anchorItem: null
    /// Where in anchorItem the menu's corner sits; set by open().
    property point anchorPoint: Qt.point(0, 0)

    /// Emitted when the user chooses the entry at `index` (the menu has closed by then).
    signal triggered(int index)

    /// Opens the menu with its top-left corner at (x, y) inside `item`.
    function open(item: Item, x: real, y: real) {
        root.anchorItem = item;
        root.anchorPoint = Qt.point(x, y);
        root.current = -1;
        loader.active = true;
    }

    /// Closes the menu without choosing anything. The window is unloaded on the next turn of
    /// the event loop, because close() is often called from inside the menu's own handlers.
    function close() {
        if (loader.active)
            Qt.callLater(() => loader.active = false);
    }

    /// Returns true if the entry at `index` can be highlighted and chosen.
    function choosable(index: int): bool {
        return index >= 0 && index < root.items.length && !root.items[index].separator;
    }

    /// Moves the highlight by `step` entries, skipping separators and wrapping around.
    function move(step: int) {
        let next = root.current;
        for (let i = 0; i < root.items.length; i++) {
            next = (next + step + root.items.length) % root.items.length;
            if (root.choosable(next)) {
                root.current = next;
                return;
            }
        }
    }

    /// Closes the menu and reports the entry at `index`.
    function choose(index: int) {
        if (!root.choosable(index))
            return;
        root.close();
        root.triggered(index);
    }

    LazyLoader {
        id: loader

        PopupWindow {
            id: popup

            // qmllint disable missing-property unqualified unresolved-type
            // The linter can't see PopupAnchor's properties through PopupWindow (Quickshell's core
            // and _Window modules import each other); they're confirmed in the installed
            // qmltypes and the v0.3.2 PopupAnchor docs.
            anchor.item: root.anchorItem
            anchor.rect.x: root.anchorPoint.x
            anchor.rect.y: root.anchorPoint.y
            // A point, not an area: 1×1 is the smallest anchor rect PopupAnchor accepts.
            anchor.rect.width: 1
            anchor.rect.height: 1
            anchor.edges: Edges.Top | Edges.Left
            anchor.gravity: Edges.Bottom | Edges.Right
            anchor.adjustment: PopupAdjustment.Flip | PopupAdjustment.Slide
            // qmllint enable missing-property unqualified unresolved-type
            grabFocus: true
            color: "transparent"
            visible: true
            implicitWidth: Tokens.menuWidth
            implicitHeight: frame.implicitHeight
            // The real window exists only from here on; focusing earlier has no effect.
            onWindowConnected: frame.forceActiveFocus()
            // An outside click makes the compositor dismiss the popup (grabFocus).
            onVisibleChanged: {
                if (!popup.visible)
                    root.close();
            }

            Rectangle {
                id: frame

                width: parent.width
                implicitHeight: list.implicitHeight + 2 * Tokens.menuPadding
                radius: Tokens.radiusTile
                color: Tokens.popup
                border.width: Tokens.borderWidth
                border.color: Tokens.menuBorder
                Keys.onUpPressed: root.move(-1)
                Keys.onDownPressed: root.move(1)
                Keys.onReturnPressed: root.choose(root.current)
                Keys.onEnterPressed: root.choose(root.current)
                Keys.onEscapePressed: root.close()

                ParallelAnimation {
                    running: true

                    NumberAnimation {
                        target: frame
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Tokens.durationQuick
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeEnter
                    }

                    NumberAnimation {
                        target: frame
                        property: "y"
                        from: -Tokens.motionPopupDrop
                        to: 0
                        duration: Tokens.durationQuick
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Tokens.easeEnter
                    }
                }

                Column {
                    id: list

                    x: Tokens.menuPadding
                    y: Tokens.menuPadding
                    width: parent.width - 2 * Tokens.menuPadding

                    Repeater {
                        model: root.items.length

                        delegate: Item {
                            id: entry

                            required property int index
                            // The items can shrink while the menu is open (a window
                            // closes) before the Repeater drops this row, so every read
                            // below tolerates a missing entry.
                            readonly property var entryData: root.items[entry.index]
                            readonly property bool separator: entry.entryData?.separator === true
                            readonly property bool highlighted: entry.index === root.current

                            width: list.width
                            height: entry.separator ? Tokens.borderWidth + 2 * Tokens.menuSeparatorMarginY : Tokens.menuItemHeight

                            Rectangle {
                                visible: entry.separator
                                x: Tokens.menuSeparatorMarginX
                                y: Tokens.menuSeparatorMarginY
                                width: parent.width - 2 * Tokens.menuSeparatorMarginX
                                height: Tokens.borderWidth
                                color: Tokens.menuSeparator
                            }

                            Rectangle {
                                visible: !entry.separator
                                anchors.fill: parent
                                radius: Tokens.radiusMenuItem
                                color: entry.highlighted ? Tokens.ink : "transparent"
                                Accessible.role: Accessible.MenuItem
                                Accessible.name: entry.entryData?.text ?? ""

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Tokens.menuItemPaddingX
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.entryData?.text ?? ""
                                    font.family: Tokens.fontUi
                                    font.pixelSize: Tokens.fontSizeBody
                                    color: entry.highlighted ? Tokens.popup : entry.entryData?.destructive === true ? Tokens.dangerText : Tokens.text
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: Tokens.menuItemPaddingX
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.entryData?.shortcut ?? ""
                                    font.family: Tokens.fontUi
                                    font.pixelSize: Tokens.fontSizeCaption
                                    color: entry.highlighted ? Tokens.menuShortcutSelected : Tokens.inkSoft
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: root.current = entry.index
                                    onClicked: root.choose(entry.index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
