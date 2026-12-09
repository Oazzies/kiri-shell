import QtQuick
import qs.components
import qs.services

// NetworkPage: the Settings page for the network: what's connected and the Wi-Fi switch,
// as in quick settings. Networks and passwords are the system tool's (ToolRow).
SettingsPage {
    title: qsTr("Network")

    SettingsNote {
        visible: !NetworkStatus.available
        text: qsTr("NetworkManager isn't running, so Kiri can't show the network.")
    }

    SettingRow {
        visible: NetworkStatus.available
        title: NetworkStatus.tile.title
        description: NetworkStatus.tile.subtitle

        Toggle {
            visible: NetworkStatus.device?.kind === "wifi"
            enabled: NetworkStatus.canToggleWifi
            label: qsTr("Wi-Fi")
            checked: NetworkStatus.wifiEnabled
            onToggled: NetworkStatus.toggleWifi()
        }
    }

    ToolRow {
        kind: "network"
        title: qsTr("Networks and connections")
        missing: qsTr("No network settings app is installed, such as nm-connection-editor.")
    }
}
