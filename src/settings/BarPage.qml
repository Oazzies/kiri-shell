pragma ComponentBehavior: Bound

import QtQuick
import "../services/SettingsModel.js" as Model
import qs.components
import qs.services

// BarPage: the Settings page for the bar: which system metrics it shows (bar.metrics).
SettingsPage {
    id: root

    title: qsTr("Bar")

    SettingsHeading {
        text: qsTr("System metrics")
    }

    Repeater {
        model: [
            {
                "id": "cpu",
                "title": qsTr("Processor"),
                "description": qsTr("How busy the CPU is.")
            },
            {
                "id": "ram",
                "title": qsTr("Memory"),
                "description": qsTr("How much RAM is in use.")
            },
            {
                "id": "gpu",
                "title": qsTr("Graphics"),
                "description": qsTr("How busy the GPU is, where it can be read.")
            },
            {
                "id": "disk",
                "title": qsTr("Storage"),
                "description": qsTr("How full the system drive is.")
            }
        ]

        delegate: SettingRow {
            id: row

            required property var modelData

            width: parent.width
            title: row.modelData.title
            description: row.modelData.description

            Toggle {
                label: row.modelData.title
                checked: Config.barMetrics.includes(row.modelData.id)
                onToggled: checked => {
                    const next = Model.toggleMetric(Config.barMetrics, row.modelData.id, checked);
                    if (Model.sameList(next, Model.METRICS))
                        Settings.reset("bar.metrics");
                    else
                        Settings.change("bar.metrics", next);
                }
            }
        }
    }

    SettingsNote {
        text: qsTr("The bar stops reading them while a window is fullscreen.")
    }
}
