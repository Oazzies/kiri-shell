import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services/ShareModel.js" as ShareModel
import qs.components
import qs.services
import qs.theme

// ShareCard: one screen's card in the screen-share picker: "Share this screen?", the screen's
// name and size, Cancel and Share. Only the card is a surface, centred on its screen on the
// Top layer, so the rest of the screen stays visible and a fullscreen window stays above it.
// The card on the focused window's screen holds the keyboard (Enter shares, Escape cancels,
// Tab moves), like a dialog, until the request ends; the other cards answer to clicks only,
// as labwc keeps the keyboard with the card that holds it. A card under a fullscreen window
// never takes the keyboard: the window (a game, say) keeps it, and the user answers on
// another screen or once fullscreen ends. It fades and grows in like a popup, and fades out
// once the request is answered.
// qmllint disable uncreatable-type
// Quickshell's tooling types export PanelWindow only as an uncreatable interface; the
// creatable implementation (WlrLayershell on Wayland) is chosen when the shell runs.
PanelWindow {
    // qmllint enable uncreatable-type
    id: root

    /// The screen this card offers.
    required property ShellScreen modelData
    /// Whether the card is asking, as opposed to fading out.
    readonly property bool asking: ScreenShare.pending && ScreenShare.offered.indexOf(root.modelData.name) >= 0

    /// Emitted when the card has faded out after the request was answered.
    signal fadedOut

    screen: root.modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Tokens.shareCardWidth
    implicitHeight: card.implicitHeight
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: !root.asking ? WlrKeyboardFocus.None : ScreenShare.keyScreen === root.modelData.name && !Windows.hasFullscreen(root.modelData) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    // Lets labwc window rules and screenshots identify the picker.
    WlrLayershell.namespace: "kiri-share"
    onAskingChanged: {
        if (root.asking) {
            // A new request came while the card was fading out.
            exit.stop();
            shareButton.forceActiveFocus();
            enter.restart();
        } else {
            enter.stop();
            exit.restart();
        }
    }
    Component.onCompleted: {
        shareButton.forceActiveFocus();
        enter.start();
    }

    Rectangle {
        id: card

        width: parent.width
        implicitHeight: column.implicitHeight + 2 * Tokens.cardPadding
        radius: Tokens.radiusPopup
        color: Tokens.popup
        border.width: Tokens.borderWidth
        border.color: Tokens.border
        opacity: 0
        scale: Tokens.motionScaleFrom
        // Escape reaches here from whichever button has the keyboard.
        Keys.onEscapePressed: ScreenShare.decline()

        Column {
            id: column

            x: Tokens.cardPadding
            y: Tokens.cardPadding
            width: parent.width - 2 * Tokens.cardPadding
            spacing: Tokens.cardGap

            Column {
                width: parent.width

                Text {
                    width: parent.width
                    text: qsTr("Share this screen?")
                    elide: Text.ElideRight
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeTitle
                    font.weight: Tokens.fontWeightEmphasis
                    color: Tokens.text
                }

                Text {
                    width: parent.width
                    text: root.modelData.name + " · " + ShareModel.sizeLabel(root.modelData.width, root.modelData.height, root.modelData.devicePixelRatio)
                    elide: Text.ElideRight
                    font.family: Tokens.fontUi
                    font.pixelSize: Tokens.fontSizeBody
                    color: Tokens.inkSoft
                }
            }

            Row {
                anchors.right: parent.right
                spacing: Tokens.buttonGap

                Button {
                    text: qsTr("Cancel")
                    onClicked: ScreenShare.decline()
                }

                Button {
                    id: shareButton

                    // Enter shares this screen; Tab reaches Cancel.
                    text: qsTr("Share")
                    kind: Button.Primary
                    onClicked: ScreenShare.share(root.modelData.name)
                }
            }
        }
    }

    ParallelAnimation {
        id: enter

        NumberAnimation {
            target: card
            property: "opacity"
            to: 1
            duration: Tokens.durationQuick
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeEnter
        }

        NumberAnimation {
            target: card
            property: "scale"
            to: 1
            duration: Tokens.durationQuick
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Tokens.easeEnter
        }
    }

    NumberAnimation {
        id: exit

        target: card
        property: "opacity"
        to: 0
        duration: Tokens.durationQuick * Tokens.exitFactor
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Tokens.easeExit
        onFinished: root.fadedOut()
    }
}
