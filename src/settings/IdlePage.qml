pragma ComponentBehavior: Bound

import QtQuick
import "../services/SettingsModel.js" as Model
import qs.components
import qs.services

// IdlePage: the Settings page for what happens when the computer is left alone: when the
// screens dim, lock and the computer suspends (idle.*).
SettingsPage {
    title: qsTr("Idle and lock")

    Repeater {
        model: [
            {
                "key": "idle.dimAfter",
                "title": qsTr("Dim the screens after"),
                "description": ""
            },
            {
                "key": "idle.lockAfter",
                "title": qsTr("Lock after"),
                "description": ""
            },
            {
                "key": "idle.suspendAfter",
                "title": qsTr("Suspend after"),
                "description": ""
            }
        ]

        delegate: SettingRow {
            id: row

            required property var modelData
            /// The setting's value now, in seconds.
            readonly property int seconds: row.modelData.key === "idle.dimAfter" ? Config.idleDimAfter : row.modelData.key === "idle.lockAfter" ? Config.idleLockAfter : Config.idleSuspendAfter
            /// The choices offered, with a hand-written value kept.
            readonly property list<int> choices: Model.withCurrent(Model.IDLE_CHOICES, row.seconds)

            width: parent.width
            title: row.modelData.title
            resettable: row.seconds !== Settings.fallback(row.modelData.key)
            onReset: Settings.reset(row.modelData.key)

            Choice {
                label: row.modelData.title
                options: row.choices.map(s => Model.durationLabel(s))
                currentIndex: row.choices.indexOf(row.seconds)
                onActivated: index => Settings.change(row.modelData.key, row.choices[index])
            }
        }
    }

    SettingsNote {
        text: Idle.heldBy === "media" ? qsTr("Something is playing, so none of these happen now.") : Idle.heldBy === "fullscreen" ? qsTr("A window is fullscreen, so none of these happen now.") : qsTr("None of these happen while something plays or a window is fullscreen.")
    }
}
