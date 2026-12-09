pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.theme

// SettingsWindow: the Kiri Settings window (Phase 11b): an ordinary window, so it moves,
// resizes, shows in the dock and Alt+Tab, and labwc stacks it like any app: it never covers
// a fullscreen game. The page list on the left, the chosen page on the right. It exists
// only while open (shell.qml loads it from Settings.shown); closing it by its title bar,
// Escape or Ctrl+W tells the Settings service.
FloatingWindow {
    id: root

    title: qsTr("Kiri Settings")
    implicitWidth: Tokens.settingsWidth
    implicitHeight: Tokens.settingsHeight
    minimumSize: Qt.size(Tokens.settingsMinWidth, Tokens.settingsMinHeight)
    color: Tokens.popup
    onClosed: Settings.close()

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Settings.close()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_W && (event.modifiers & Qt.ControlModifier)) {
                Settings.close();
                event.accepted = true;
            }
        }

        PageList {
            id: list

            width: Tokens.settingsPageListWidth
            height: parent.height
            focus: true
        }

        Loader {
            x: list.width
            width: parent.width - list.width
            height: parent.height
            // Each page is <Id>Page.qml in this folder; a page is created only while shown.
            source: Settings.page.charAt(0).toUpperCase() + Settings.page.slice(1) + "Page.qml"
        }
    }
}
