pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// BluetoothStatus: the Bluetooth tile's state, through BlueZ (Linux's Bluetooth service, over
// D-Bus). The tile switches the default adapter on and off and counts connected devices;
// pairing belongs to the system settings. Without an adapter (or BlueZ), `available` is false
// and the tile hides; it comes back when one appears.
Singleton {
    id: root

    // qmllint disable unresolved-type missing-property
    // The linter can't resolve Quickshell.Bluetooth's types or see `values` on its untyped
    // object models; both are confirmed in the installed quickshell-bluetooth.qmltypes and the
    // v0.3.2 docs (BluetoothAdapter, ObjectModel).
    /// The default Bluetooth adapter, or null.
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    /// True when there's an adapter.
    readonly property bool available: root.adapter !== null
    /// True while the adapter is on.
    readonly property bool enabled: root.available && root.adapter.enabled
    /// True when the adapter is blocked (rfkill, such as airplane mode) and can't be switched on here.
    readonly property bool blocked: root.available && root.adapter.state === BluetoothAdapterState.Blocked
    /// How many devices are connected.
    readonly property int connectedCount: root.enabled ? root.adapter.devices.values.filter(d => d.connected).length : 0
    // qmllint enable unresolved-type missing-property
    /// What the tile says under its title.
    readonly property string subtitle: root.blocked ? "Blocked" : !root.enabled ? "Off" : root.connectedCount > 0 ? root.connectedCount + " connected" : "On"

    /// Switches the adapter on or off.
    function toggle(): void {
        if (!root.available || root.blocked)
            return;
        console.info(Log.bluetooth, "adapter " + (root.adapter.enabled ? "off" : "on"));
        root.adapter.enabled = !root.adapter.enabled;
    }

    onAvailableChanged: {
        if (root.available)
            console.info(Log.bluetooth, "adapter " + root.adapter.name);
        else
            console.warn(Log.bluetooth, "the Bluetooth adapter went away; the tile is hidden");
    }
}
