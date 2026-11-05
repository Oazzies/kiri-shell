.pragma library

// NetworkModel: what the network tile and the bar's network icon say, from plain
// descriptions of the network devices, kept apart from Quickshell so qmltestrunner can test
// it. services/NetworkStatus.qml turns Quickshell's devices into these descriptions.

/**
 * Returns the index in `devices` of the device to show, or -1 for none. A device is
 * { kind, connected }, kind being "wifi" or "wired". A connected device beats one that
 * isn't, and Wi-Fi beats wired between equals: a laptop on Wi-Fi with a dock's unplugged
 * Ethernet shows Wi-Fi, a desktop with no Wi-Fi shows Ethernet.
 */
function primary(devices) {
    let best = -1;
    let bestScore = -1;
    for (let i = 0; i < devices.length; i++) {
        const d = devices[i];
        if (d.kind !== "wifi" && d.kind !== "wired")
            continue;
        const score = (d.connected ? 2 : 0) + (d.kind === "wifi" ? 1 : 0);
        if (score > bestScore) {
            best = i;
            bestScore = score;
        }
    }
    return best;
}

/**
 * Returns { title, subtitle, active } for the tile, from `device` ({ kind, connected,
 * network, hasLink }, network being the Wi-Fi network's name), whether Wi-Fi is switched
 * on, and the internet check's result: "full", "limited", "portal", "none" or "unknown".
 * A null device gives a tile saying there's no network.
 */
function describe(device, wifiEnabled, connectivity) {
    if (device === null)
        return {
            "title": "Network",
            "subtitle": "No network device",
            "active": false
        };
    const wifi = device.kind === "wifi";
    const title = wifi ? "Wi-Fi" : "Ethernet";
    if (wifi && !wifiEnabled)
        return {
            "title": title,
            "subtitle": "Off",
            "active": false
        };
    if (!device.connected)
        return {
            "title": title,
            "subtitle": wifi ? "Not connected" : (device.hasLink ? "Not connected" : "No cable"),
            "active": false
        };
    let subtitle = wifi && device.network ? device.network : "Connected";
    if (connectivity === "portal")
        subtitle = "Sign-in needed";
    else if (connectivity === "limited" || connectivity === "none")
        subtitle = "No internet";
    return {
        "title": title,
        "subtitle": subtitle,
        "active": true
    };
}
