import QtQuick
import qs.components
import qs.services
import qs.theme

// AppearancePage: the Settings page for how Kiri looks: the theme and icon style (the same
// switches as quick settings, kept in the state file), the sun (desktop.sun.*) and reduced
// motion (motion.reduced).
SettingsPage {
    title: qsTr("Appearance")

    SettingRow {
        title: qsTr("Theme")
        description: qsTr("Dusk is the dark theme. Apps follow it too.")

        SegmentedControl {
            width: Tokens.settingsControlWidth
            options: [qsTr("Kiri"), qsTr("Dusk")]
            currentIndex: Appearance.dusk ? 1 : 0
            onActivated: index => Appearance.setDusk(index === 1)
        }
    }

    SettingRow {
        visible: AppIcons.available
        title: qsTr("App icons")
        description: qsTr("Logos in Kiri's style, or each app's own icon.")

        SegmentedControl {
            width: Tokens.settingsControlWidth
            options: [qsTr("Kiri"), qsTr("Apps' own")]
            currentIndex: AppIcons.kiriStyle ? 0 : 1
            onActivated: index => AppIcons.setStyle(index === 0 ? "kiri" : "apps")
        }
    }

    SettingRow {
        title: qsTr("Sun")
        description: qsTr("The circle on the wallpaper.")

        Toggle {
            label: qsTr("Sun")
            checked: Config.sunVisible
            onToggled: checked => checked ? Settings.reset("desktop.sun.visible") : Settings.change("desktop.sun.visible", false)
        }
    }

    SettingRow {
        visible: Config.sunColor !== ""
        title: qsTr("Sun colour")
        description: qsTr("%1, set in the config file. Reset brings back the theme's.").arg(Config.sunColor)
        resettable: true
        onReset: Settings.reset("desktop.sun.color")
    }

    SettingRow {
        title: qsTr("Reduce motion")
        description: qsTr("Every animation becomes a short fade.")

        Toggle {
            label: qsTr("Reduce motion")
            checked: Config.motionReduced
            onToggled: checked => checked ? Settings.change("motion.reduced", true) : Settings.reset("motion.reduced")
        }
    }
}
