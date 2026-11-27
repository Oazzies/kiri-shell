pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "TrafficModel.js" as TrafficModel
import qs.theme

// Traffic: the network traffic the bar shows, upload and download of the device the network
// tile shows. The kernel has no event for "bytes moved", so its counters in /proc/net/dev
// are read on a timer (the one kind the rules allow): once a second, and only while some
// screen shows its bar, so a fullscreen game on every screen stops it. Reading is
// asynchronous. The maths and units are in TrafficModel.js.
Singleton {
    id: root

    /// True while there's a device to measure and its counters can be read.
    readonly property bool available: root.device !== "" && !root.failed
    /// Download rate in bits per second, or -1 while unknown (the first second, after a
    /// reset).
    readonly property real down: root.current ? root.current.down : -1
    /// Upload rate in bits per second, or -1 while unknown.
    readonly property real up: root.current ? root.current.up : -1
    /// The download rate as shown, such as "4.5 Mb/s", or "– b/s".
    readonly property string downText: TrafficModel.format(root.down)
    /// The upload rate as shown.
    readonly property string upText: TrafficModel.format(root.up)
    /// The interface measured, such as "enp4s0", or "".
    readonly property string device: NetworkStatus.device?.name ?? ""
    /// True while the counters are being read: a device to measure and the bar on screen (on
    /// the main screen, not under a fullscreen window).
    readonly property bool watching: root.device !== "" && Screens.main !== null && !Windows.hasFullscreen(Screens.main)

    // QML has no private properties; only this file writes these.
    /// Internal: the latest rate, { down, up }, or null. A var: a plain object.
    property var current: null
    /// Internal: the previous reading, { rx, tx, at } (at in ms), or null.
    property var last: null
    /// Internal: the file couldn't be read, or the device isn't in it; said once.
    property bool failed: false

    // A reading taken before a pause would average over the pause.
    onWatchingChanged: {
        root.last = null;
        root.current = null;
    }
    onDeviceChanged: {
        root.last = null;
        root.current = null;
        root.failed = false;
    }

    // Says once why there are no figures; the next good reading clears it.
    function fail(reason: string): void {
        if (!root.failed)
            console.warn(Log.traffic, reason + "; traffic shows dashes");
        root.failed = true;
        root.current = null;
        root.last = null;
    }

    FileView {
        id: file

        // Set only while watching: setting it takes the first reading, clearing it lets go.
        path: root.watching ? "/proc/net/dev" : ""
        blockLoading: false
        // Errors are reported through our own category instead of Quickshell's.
        printErrors: false
        onLoaded: {
            const counters = TrafficModel.parse(file.text())[root.device];
            if (!counters) {
                root.fail(root.device + " isn't in /proc/net/dev");
                return;
            }
            root.failed = false;
            const now = Date.now();
            root.current = TrafficModel.rate(root.last, counters, root.last ? (now - root.last.at) / 1000 : 0);
            root.last = {
                "rx": counters.rx,
                "tx": counters.tx,
                "at": now
            };
        }
        onLoadFailed: error => root.fail("cannot read /proc/net/dev (" + FileViewError.toString(error) + ")")
    }

    Timer {
        interval: Tokens.trafficInterval
        repeat: true
        running: root.watching
        onTriggered: file.reload()
    }
}
