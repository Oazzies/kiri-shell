import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme

// Bar: the top bar on one screen, as in design/Main.dc.html: the clock in the middle and the
// status area on the right, on the panel colour with a 1 px bottom border. It sits above
// normal windows (layer-shell Top on Wayland), which labwc hides under fullscreen windows,
// and it never takes keyboard focus.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
// PanelWindow is the type the v0.3.2 docs tell shells to use.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this bar belongs to: the main screen, supplied by Variants in shell.qml.
    required property ShellScreen modelData
    /// The screen's name, kept for the removal log line: when a monitor goes away, modelData
    /// is already null by the time this window is destroyed.
    property string screenName

    screen: root.modelData
    implicitHeight: Tokens.barHeight
    exclusiveZone: Tokens.barHeight
    color: Tokens.panel
    aboveWindows: true
    focusable: false
    // Lets labwc window rules (Phase 1) and screenshots identify the bar's surfaces.
    WlrLayershell.namespace: "kiri-bar"
    Component.onCompleted: {
        root.screenName = root.modelData.name;
        console.info(Log.bar, "bar created on " + root.screenName);
    }
    Component.onDestruction: console.info(Log.bar, "bar removed from " + root.screenName)

    anchors {
        top: true
        left: true
        right: true
    }

    ClockButton {
        anchors.centerIn: parent
        screen: root.modelData
    }

    StatusArea {
        screen: root.modelData
        anchors.right: parent.right
        anchors.rightMargin: Tokens.barPaddingX
        anchors.verticalCenter: parent.verticalCenter
    }

    Rectangle {
        height: Tokens.borderWidth
        color: Tokens.border

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
    }
}
