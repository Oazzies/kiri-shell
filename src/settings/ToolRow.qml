import QtQuick
import qs.components
import qs.services

// ToolRow: a Settings row that opens the system tool for what Kiri doesn't manage itself
// (Wi-Fi networks, pairing, sound devices), or says none is installed.
SettingRow {
    id: root

    /// Which tool: "network", "bluetooth" or "sound" (Settings.toolIds).
    property string kind
    /// The installed tool as { id, name }, or null.
    readonly property var tool: Settings.tool(root.kind)
    /// What to say when no tool is installed, naming one that would do.
    property string missing

    description: root.tool ? qsTr("Opens %1.").arg(root.tool.name) : root.missing

    Button {
        text: qsTr("Open")
        enabled: root.tool !== null
        onClicked: Settings.openTool(root.kind)
    }
}
