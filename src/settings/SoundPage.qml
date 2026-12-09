import QtQuick
import qs.components
import qs.services
import qs.theme

// SoundPage: the Settings page for sound: the output's volume and mute, as in quick
// settings. Choosing devices is the system tool's (ToolRow).
SettingsPage {
    title: qsTr("Sound")

    SettingsNote {
        visible: !Audio.available
        text: qsTr("No sound output found.")
    }

    SettingRow {
        visible: Audio.available
        title: qsTr("Volume")
        description: Audio.deviceName

        Slider {
            width: Tokens.settingsControlWidth
            label: qsTr("Volume")
            value: Math.min(1, Audio.volume)
            onMoved: value => Audio.setVolume(value)
        }
    }

    SettingRow {
        visible: Audio.available
        title: qsTr("Mute")

        Toggle {
            label: qsTr("Mute")
            checked: Audio.muted
            onToggled: Audio.toggleMute()
        }
    }

    ToolRow {
        kind: "sound"
        title: qsTr("Devices and apps")
        missing: qsTr("No sound settings app is installed, such as pavucontrol.")
    }
}
