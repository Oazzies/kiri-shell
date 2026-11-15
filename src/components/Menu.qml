pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "MenuModel.js" as MenuModel
import qs.theme

// Menu: the context menu from design/Controls.dc.html. It opens at a point inside an item
// (usually where the user right-clicked) and drops in like the design's popups. Up/Down
// move, Enter chooses and Escape closes; a click outside closes it (the compositor dismisses
// a popup that grabs). Its window exists only while it's open.
//
// Entries can also be disabled (soft, skipped by the keys), carry the design's checkbox or
// radio mark (Controls "Selection"), or open a submenu (a chevron). A submenu entry doesn't
// close the menu: it emits submenuRequested(), and the owner swaps the entries in place,
// with a "back" entry first (the tray's menus). Right opens a submenu, Left or Backspace goes
// back. The keyboard rules are in MenuModel.js.
//
// Qt sends the app's key events to an open popup, but the popup window never becomes active,
// so `focus: true` alone gives no item the keys: the menu forces focus onto itself when it
// opens. On a surface that takes no keyboard (the dock) the keys come through the popup's
// grab: labwc 0.20.3 gives the grabbing popup the keyboard, and gives it back when the popup
// closes. Qt asks for the grab with the serial of the input event that opened the menu, so a
// menu opened without one (from IPC) gets no keys.
Item {
    id: root

    /// The entries, in order. Each is a plain object: { text, shortcut, destructive,
    /// separator, disabled, check ("", "checkbox" or "radio"), checked, submenu, back }.
    /// Only text is required; { separator: true } draws a separator. They may change while
    /// the menu is open. A var because the entries are plain JS objects.
    property var items: []
    /// Whether a change of height while open reopens the window at its new size (see
    /// onItemsChanged). Off by default: reopening asks for a new grab without a new input
    /// event, which the compositor may refuse (the dock's menu has no other input to use).
    property bool reopenToResize: false
    /// True while the menu is open, including the moment its window is being reopened.
    readonly property bool opened: loader.active || root.reopening
    /// Index of the highlighted entry, or -1.
    property int current: -1
    /// True once a key moved the highlight: new entries then get one too.
    property bool keyed: false
    /// True while some entry draws a mark or is a back entry: every label makes room.
    readonly property bool marked: MenuModel.hasMarks(root.view) || root.view.some(e => e.back === true)
    /// The entries drawn: `items`, except that an open menu whose entries are passing through
    /// empty (an owner re-reading them) keeps drawing the ones it was laid out for, so its
    /// height holds. They can't be chosen meanwhile: choosing reads `items`.
    readonly property var view: root.items.length === 0 && loader.active ? root.shownItems : root.items

    /// The item the menu was opened in; set by open().
    property Item anchorItem: null
    /// Where in anchorItem the menu's corner sits; set by open().
    property point anchorPoint: Qt.point(0, 0)
    /// Internal: the entries the window was laid out for.
    property var shownItems: []
    /// Internal: true while the window is closed to be opened again at a new size.
    property bool reopening: false
    /// Internal: the submenu entries opened, outermost first, so going back highlights the
    /// one the user came from. A var: a list of indexes.
    property var trail: []
    /// Internal: the entry to highlight when the entries next change, or -1.
    property int returnTo: -1

    /// Emitted when the user chooses the entry at `index` (the menu has closed by then).
    signal triggered(int index)
    /// Emitted when the user opens the submenu entry at `index`; the menu stays open.
    signal submenuRequested(int index)
    /// Emitted when the user chooses a back entry, or presses Left or Backspace.
    signal backRequested

    onItemsChanged: {
        // Passing through empty: the highlight and the way back wait for the entries.
        if (root.items.length === 0 && loader.active)
            return;
        if (root.returnTo >= 0 && MenuModel.choosable(root.items, root.returnTo))
            root.current = root.returnTo;
        else if (!MenuModel.choosable(root.items, root.current))
            root.current = root.keyed ? MenuModel.step(root.items, -1, 1) : -1;
        root.returnTo = -1;
        // A window that must change height is opened again instead: resized while shown, a
        // grabbing popup stops being drawn (Quickshell 0.3.2 and Qt 6.12 send two reposition
        // requests, labwc 0.20.3 answers the last, and Qt waits on; backlog B-022).
        if (root.reopenToResize && loader.active && !root.reopening && root.items.length > 0 && !MenuModel.sameShape(root.shownItems, root.items)) {
            root.reopening = true;
            Qt.callLater(root.reopen);
        }
    }

    /// Opens the menu with its top-left corner at (x, y) inside `item`.
    function open(item: Item, x: real, y: real) {
        root.anchorItem = item;
        root.anchorPoint = Qt.point(x, y);
        root.current = -1;
        root.keyed = false;
        root.trail = [];
        root.returnTo = -1;
        root.shownItems = root.items;
        loader.active = true;
    }

    /// Closes the menu without choosing anything. The window is unloaded on the next turn of
    /// the event loop, because close() is often called from inside the menu's own handlers.
    function close() {
        root.reopening = false;
        if (loader.active)
            Qt.callLater(() => loader.active = false);
    }

    /// Undoes the last submenuRequested() when the owner can't show that submenu: the
    /// highlight goes back to its entry.
    function submenuRefused(): void {
        if (root.trail.length === 0)
            return;
        root.current = root.trail[root.trail.length - 1];
        root.trail = root.trail.slice(0, -1);
    }

    /// Asks the owner to go back from a submenu; the entry it came from is highlighted.
    function goBack(): void {
        root.returnTo = root.trail.length > 0 ? root.trail[root.trail.length - 1] : -1;
        root.trail = root.trail.slice(0, -1);
        root.backRequested();
    }

    // Opens the window again for the current entries (see onItemsChanged). Deferred twice:
    // the change usually comes from inside the window's own key handler.
    function reopen(): void {
        if (!root.reopening)
            return;
        loader.active = false;
        Qt.callLater(() => {
            if (!root.reopening)
                return;
            // Noted only now, as the window is laid out: the entries may have changed again
            // since the old one closed.
            root.shownItems = root.items;
            loader.active = true;
            root.reopening = false;
        });
    }

    /// Returns true if the entry at `index` can be highlighted and chosen.
    function choosable(index: int): bool {
        return MenuModel.choosable(root.items, index);
    }

    /// Moves the highlight by `step` entries, skipping separators and disabled entries and
    /// wrapping around.
    function move(step: int) {
        root.keyed = true;
        root.current = MenuModel.step(root.items, root.current, step);
    }

    /// Chooses the entry at `index`: a back entry goes back, a submenu entry opens, any other
    /// closes the menu and is reported.
    function choose(index: int) {
        if (!root.choosable(index))
            return;
        const entry = root.items[index];
        if (entry.back === true) {
            root.goBack();
        } else if (entry.submenu === true) {
            root.trail = root.trail.concat([index]);
            root.current = -1;
            root.submenuRequested(index);
        } else {
            root.close();
            root.triggered(index);
        }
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
                if (!popup.visible && !root.reopening)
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
                Keys.onRightPressed: {
                    if (root.items[root.current]?.submenu === true)
                        root.choose(root.current);
                }
                Keys.onLeftPressed: root.goBack()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Backspace) {
                        root.goBack();
                        event.accepted = true;
                    }
                }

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
                        model: root.view.length

                        delegate: Item {
                            id: entry

                            required property int index
                            // The items can shrink while the menu is open (a window
                            // closes) before the Repeater drops this row, so every read
                            // below tolerates a missing entry.
                            readonly property var entryData: root.view[entry.index]
                            readonly property bool separator: entry.entryData?.separator === true
                            readonly property bool highlighted: entry.index === root.current
                            readonly property bool disabled: entry.entryData?.disabled === true
                            readonly property string check: entry.entryData?.check ?? ""
                            readonly property bool checked: entry.entryData?.checked === true
                            readonly property color ink: entry.highlighted ? Tokens.popup : Tokens.ink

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

                                // The mark column: the design's checkbox or radio button, or
                                // the back chevron. Inverted on the highlighted row.
                                Rectangle {
                                    x: Tokens.menuItemPaddingX
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: entry.check !== ""
                                    width: Tokens.selectionSize
                                    height: Tokens.selectionSize
                                    radius: entry.check === "radio" ? width / 2 : Tokens.selectionCheckboxRadius
                                    color: entry.check === "checkbox" && entry.checked ? entry.ink : entry.highlighted ? Tokens.ink : Tokens.popup
                                    border.width: !entry.checked ? Tokens.selectionBorderWidth : entry.check === "radio" ? Tokens.selectionRadioRing : 0
                                    border.color: entry.checked ? entry.ink : entry.highlighted ? Tokens.popup : Tokens.borderStrong
                                    opacity: entry.disabled ? Tokens.disabledOpacity : 1

                                    Icon {
                                        anchors.centerIn: parent
                                        visible: entry.check === "checkbox" && entry.checked
                                        width: Tokens.selectionTickSize
                                        height: Tokens.selectionTickSize
                                        name: "tick"
                                        color: entry.highlighted ? Tokens.ink : Tokens.popup
                                    }
                                }

                                Icon {
                                    x: Tokens.menuItemPaddingX + (Tokens.selectionSize - Tokens.menuChevronSize) / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: entry.entryData?.back === true
                                    width: Tokens.menuChevronSize
                                    height: Tokens.menuChevronSize
                                    name: "chevronLeft"
                                    color: entry.highlighted ? Tokens.popup : Tokens.text
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Tokens.menuItemPaddingX + (root.marked ? Tokens.selectionSize + Tokens.selectionGap : 0)
                                    // Short of the chevron or the shortcut, whichever the entry has.
                                    anchors.right: entry.entryData?.submenu === true ? chevron.left : trailing.left
                                    anchors.rightMargin: entry.entryData?.submenu === true ? Tokens.selectionGap : 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.entryData?.text ?? ""
                                    elide: Text.ElideRight
                                    font.family: Tokens.fontUi
                                    font.pixelSize: Tokens.fontSizeBody
                                    color: entry.highlighted ? Tokens.popup : entry.disabled ? Tokens.controlDisabledText : entry.entryData?.destructive === true ? Tokens.dangerText : Tokens.text
                                }

                                Icon {
                                    id: chevron

                                    anchors.right: parent.right
                                    anchors.rightMargin: Tokens.menuItemPaddingX
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: entry.entryData?.submenu === true
                                    width: Tokens.menuChevronSize
                                    height: Tokens.menuChevronSize
                                    name: "chevronRight"
                                    color: entry.highlighted ? Tokens.popup : entry.disabled ? Tokens.controlDisabledText : Tokens.text
                                }

                                Text {
                                    id: trailing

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
                                    onEntered: {
                                        if (root.choosable(entry.index))
                                            root.current = entry.index;
                                    }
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
