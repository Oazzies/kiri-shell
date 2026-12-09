import QtQuick
import qs.services

// AboutPage: the Settings page about Kiri itself: where its settings live, and the
// settings that only the config file holds.
SettingsPage {
    title: qsTr("About")

    SettingsNote {
        text: qsTr("Kiri is a desktop shell on labwc. Settings changed here are saved in its config file, one at a time; the rest of the file stays as it is.")
    }

    SettingRow {
        title: qsTr("Config file")
        description: Config.path + (Config.readState === "missing" ? " " + qsTr("(not made yet: Kiri uses its defaults)") : Config.readState === "failed" ? " " + qsTr("(can't be read)") : "")
    }

    SettingsNote {
        text: qsTr("Only the file holds the sun's colour, app icon fixes and the update command; docs/config.md lists every setting.")
    }
}
