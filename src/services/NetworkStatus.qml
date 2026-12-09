pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import "NetworkModel.js" as NetworkModel

// NetworkStatus: the network connection, as the network tile and the bar's network icon show
// it, through NetworkManager (the service that manages network connections; Quickshell talks
// to it over D-Bus). It shows one device: a connected one, Wi-Fi first (NetworkModel.js). The
// tile switches Wi-Fi on and off; choosing a Wi-Fi network belongs to the system settings.
// Without NetworkManager, `available` is false and the network tile and icon hide.
Singleton {
    id: root

    /// True when NetworkManager answers.
    readonly property bool available: Networking.backend === NetworkBackendType.NetworkManager
    // qmllint disable missing-property
    // The linter can't see `values` on Quickshell's untyped object models (ObjectModel in the
    // v0.3.2 docs); it's there at run time.
    /// The devices as NetworkModel takes them. A var: a list of plain objects.
    readonly property var described: root.available ? Networking.devices.values.map(d => ({
                "name": d.name,
                "kind": d.type === DeviceType.Wifi ? "wifi" : d.type === DeviceType.Wired ? "wired" : "none",
                "connected": d.connected,
                "network": d.type === DeviceType.Wifi ? (d.networks.values.find(n => n.connected)?.name ?? "") : "",
                "hasLink": (d as WiredDevice)?.hasLink ?? true
            })) : []
    // qmllint enable missing-property
    /// The device shown, as NetworkModel describes it (plus `name`, its interface, such as
    /// "enp4s0"), or null.
    readonly property var device: {
        const i = NetworkModel.primary(root.described);
        return i < 0 ? null : root.described[i];
    }
    /// What the tile says: { title, subtitle, active }.
    readonly property var tile: NetworkModel.describe(root.device, Networking.wifiEnabled, root.connectivityName)
    /// True when the device shown is connected.
    readonly property bool connected: root.tile.active
    /// True while Wi-Fi is switched on (in software; see canToggleWifi for the hardware).
    readonly property bool wifiEnabled: root.available && Networking.wifiEnabled
    /// True when the tile can switch Wi-Fi: the device shown is Wi-Fi and its radio isn't
    /// switched off in hardware.
    readonly property bool canToggleWifi: root.device?.kind === "wifi" && Networking.wifiHardwareEnabled
    /// Internal: the internet check's result, as NetworkModel takes it.
    readonly property string connectivityName: {
        switch (Networking.connectivity) {
        case NetworkConnectivity.Full:
            return "full";
        case NetworkConnectivity.Limited:
            return "limited";
        case NetworkConnectivity.Portal:
            return "portal";
        case NetworkConnectivity.None:
            return "none";
        default:
            return "unknown";
        }
    }

    /// Switches Wi-Fi on or off.
    function toggleWifi(): void {
        if (!root.canToggleWifi)
            return;
        console.info(Log.network, "wifi " + (Networking.wifiEnabled ? "off" : "on"));
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    onAvailableChanged: {
        if (root.available)
            console.info(Log.network, "connected to NetworkManager");
        else
            console.warn(Log.network, "NetworkManager is not answering; the network tile is hidden");
    }
}
