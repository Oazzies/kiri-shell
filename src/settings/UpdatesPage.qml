import QtQuick
import "../services/SettingsModel.js" as Model
import qs.components
import qs.services

// UpdatesPage: the Settings page for system updates: how often Kiri checks
// (updates.interval), what it found, and the command "Update now" runs (set in the file).
SettingsPage {
    id: root

    readonly property list<int> intervals: Model.withCurrent(Model.UPDATE_CHOICES, Config.updatesInterval)

    title: qsTr("Updates")

    SettingRow {
        title: Updates.problem !== "" ? qsTr("Can't check for updates") : Updates.available ? Updates.title : qsTr("Up to date")
        description: Updates.problem

        Button {
            visible: Updates.available
            kind: Button.Primary
            text: qsTr("Update now")
            onClicked: Updates.updateNow()
        }
    }

    SettingRow {
        title: qsTr("Check")
        resettable: Config.updatesInterval !== Settings.fallback("updates.interval")
        onReset: Settings.reset("updates.interval")

        Choice {
            label: qsTr("Check for updates")
            options: root.intervals.map(h => Model.intervalLabel(h))
            currentIndex: root.intervals.indexOf(Config.updatesInterval)
            onActivated: index => Settings.change("updates.interval", root.intervals[index])
        }
    }

    SettingsNote {
        text: qsTr("Update now runs: %1. Change it as updates.command in the config file.").arg(Config.updatesCommand.join(" "))
    }
}
