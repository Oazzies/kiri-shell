import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// ClickCatcher: a transparent window over one screen, below the bar, while a popup is open
// on another screen. A click on it closes the popup instead of reaching the window under it,
// so clicking away works on every monitor. The popup's own screen needs none: its surface
// catches clicks itself (components/PopupSurface.qml). It never takes the keyboard.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "greige-popup-catcher"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // qmllint disable missing-property
    // `margins` is Quickshell's value type (Quickshell/margins, with top, left, right and
    // bottom), confirmed in the installed quickshell-core.qmltypes; the linter can't see its
    // members through PanelWindow.
    margins.top: Tokens.barHeight
    // qmllint enable missing-property

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Popups.close()
    }
}
