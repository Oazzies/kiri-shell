import QtQuick
import "../services/SettingsModel.js" as Model
import qs.components
import qs.services

// ClipboardPage: the Settings page for the clipboard history: how much it keeps
// (clipboard.maxItems) and emptying it.
SettingsPage {
    id: root

    readonly property list<int> sizes: Model.withCurrent(Model.CLIPBOARD_CHOICES, Config.clipboardMaxItems)

    title: qsTr("Clipboard")

    SettingsNote {
        visible: !Clipboard.available
        text: Clipboard.problem !== "" ? Clipboard.problem : qsTr("The clipboard history isn't running.")
    }

    SettingRow {
        title: qsTr("Keep")
        description: qsTr("The oldest entries go first.")
        resettable: Config.clipboardMaxItems !== Settings.fallback("clipboard.maxItems")
        onReset: Settings.reset("clipboard.maxItems")

        Choice {
            label: qsTr("Clipboard entries kept")
            options: root.sizes.map(n => qsTr("%1 entries").arg(n))
            currentIndex: root.sizes.indexOf(Config.clipboardMaxItems)
            onActivated: index => Settings.change("clipboard.maxItems", root.sizes[index])
        }
    }

    SettingRow {
        title: qsTr("Clear the history")
        description: qsTr("Removes every entry. What's on the clipboard now stays.")

        Button {
            kind: Button.Danger
            enabled: Clipboard.available && Clipboard.entries.length > 0
            text: qsTr("Clear")
            onClicked: Clipboard.clear()
        }
    }
}
