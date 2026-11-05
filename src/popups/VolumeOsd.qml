pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs.theme

// VolumeOsd: the volume pill from design/Launcher.dc.html, centred above the bottom of the
// screen services/Osd.qml picks, while that service says it shows. It takes no clicks and no
// keyboard, and its window exists only while it shows. The design draws no motion for it: it
// fades in and out like a popup.
Scope {
    id: root

    LazyLoader {
        active: Osd.screen !== null && (Osd.shown || Osd.leaving)

        // qmllint disable uncreatable-type
        // Quickshell's tooling types export PanelWindow only as an uncreatable interface;
        // the creatable implementation (WlrLayershell on Wayland) is chosen when the shell
        // runs.
        PanelWindow {
            // qmllint enable uncreatable-type
            screen: Osd.screen
            color: "transparent"
            implicitWidth: Tokens.osdWidth
            implicitHeight: Tokens.osdHeight
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "greige-osd"
            // An empty input region: clicks pass through to the window below.
            mask: Region {}

            anchors.bottom: true

            // qmllint disable missing-property
            // `margins` is Quickshell's value type (Quickshell/margins), confirmed in the
            // installed quickshell-core.qmltypes; the linter can't see its members through
            // PanelWindow.
            margins.bottom: Tokens.osdBottom
            // qmllint enable missing-property

            Rectangle {
                id: pill

                anchors.fill: parent
                color: Tokens.popup
                border.width: Tokens.borderWidth
                border.color: Tokens.border
                radius: Tokens.radiusOsd
                opacity: 0
                states: State {
                    when: Osd.shown

                    PropertyChanges {
                        pill.opacity: 1
                    }
                }
                transitions: [
                    Transition {
                        to: "*"

                        NumberAnimation {
                            property: "opacity"
                            duration: Osd.shown ? Tokens.durationQuick : Tokens.durationQuick * Tokens.exitFactor
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Osd.shown ? Tokens.easeEnter : Tokens.easeExit
                        }
                    }
                ]
                onOpacityChanged: {
                    if (pill.opacity === 0)
                        Osd.finishedLeaving();
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Tokens.osdPaddingX
                    spacing: Tokens.osdGap

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Tokens.osdIconSize
                        height: Tokens.osdIconSize
                        name: Audio.muted ? "volumeMuted" : "volume"
                        surface: Tokens.popup
                    }

                    Rectangle {
                        id: track

                        anchors.verticalCenter: parent.verticalCenter
                        width: Tokens.osdWidth - 2 * Tokens.osdPaddingX - Tokens.osdIconSize - Tokens.osdValueWidth - 2 * Tokens.osdGap
                        height: Tokens.osdBarHeight
                        radius: Tokens.osdBarRadius
                        color: Tokens.wallpaper

                        Rectangle {
                            width: track.width * Math.min(1, Audio.volume)
                            height: parent.height
                            radius: Tokens.osdBarRadius
                            // Muted keeps the level, drawn softer; the design has no muted state.
                            color: Audio.muted ? Tokens.inkSoft : Tokens.ink
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Tokens.osdValueWidth
                        horizontalAlignment: Text.AlignRight
                        text: Audio.percent
                        color: Audio.muted ? Tokens.inkSoft : Tokens.text
                        font.family: Tokens.fontDisplay
                        font.pixelSize: Tokens.fontSizeHeading
                        font.weight: Tokens.fontWeightDisplay
                    }
                }
            }
        }
    }
}
