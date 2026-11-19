import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme

// IdleDim: the veil that dims one screen when idle (services/Idle.qml), fading in. It's a
// layer-shell surface on the overlay layer, over windows, the bar and popups, that takes no
// input: the first key or mouse move ends idle, and shell.qml then removes the veil at once,
// so the screen is bright again the moment it's used. Never shown over a fullscreen window:
// idle is held off while one is open.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this veil covers, supplied by Variants over Quickshell.screens.
    required property ShellScreen modelData

    screen: root.modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "kiri-idle"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // An empty input region: clicks go through to whatever is under the veil.
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        color: Tokens.clockBlack

        NumberAnimation on opacity {
            from: 0
            to: Tokens.idleDimOpacity
            duration: Tokens.durationSlow
            easing.type: Easing.Linear
        }
    }
}
