import QtQuick
import qs.components
import qs.services

// BluetoothPage: the Settings page for Bluetooth: the adapter's switch and what's connected,
// as in quick settings. Pairing is the system tool's (ToolRow).
SettingsPage {
    title: qsTr("Bluetooth")

    SettingsNote {
        visible: !BluetoothStatus.available
        text: qsTr("No Bluetooth adapter found.")
    }

    SettingRow {
        visible: BluetoothStatus.available
        title: qsTr("Bluetooth")
        description: BluetoothStatus.subtitle

        Toggle {
            enabled: !BluetoothStatus.blocked
            label: qsTr("Bluetooth")
            checked: BluetoothStatus.enabled
            onToggled: BluetoothStatus.toggle()
        }
    }

    ToolRow {
        kind: "bluetooth"
        title: qsTr("Devices and pairing")
        missing: qsTr("No Bluetooth settings app is installed, such as blueman.")
    }
}
