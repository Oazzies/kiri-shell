import QtQuick
import qs.components
import qs.services

// NotificationsPage: the Settings page for notifications: Do not disturb, as in quick
// settings, and what happens during a fullscreen window.
SettingsPage {
    title: qsTr("Notifications")

    SettingRow {
        title: qsTr("Do not disturb")
        description: qsTr("Notifications go to the list by the calendar without showing.")

        Toggle {
            label: qsTr("Do not disturb")
            checked: Notifications.doNotDisturb
            onToggled: checked => Notifications.setDoNotDisturb(checked)
        }
    }

    SettingsNote {
        text: Notifications.autoQuiet ? qsTr("A window is fullscreen, so notifications wait until it isn't.") : qsTr("While a window is fullscreen, such as a game, notifications wait until it isn't.")
    }
}
