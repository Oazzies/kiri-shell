pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// Power: the power profile and the battery, through power-profiles-daemon and UPower (system
// services, over D-Bus). Quickshell's PowerProfiles can't tell whether the daemon is there,
// so one `busctl status` at start asks the system bus; without it the profile switch hides.
// The battery shows only on a machine with one.
Singleton {
    id: root

    /// True when power-profiles-daemon answers.
    readonly property bool profilesAvailable: root.daemonFound
    /// The profiles to offer, in order: names as shown.
    readonly property list<string> profileNames: PowerProfiles.hasPerformanceProfile ? ["Power saver", "Balanced", "Performance"] : ["Power saver", "Balanced"]
    /// The current profile's index in `profileNames`.
    readonly property int profileIndex: PowerProfiles.profile === PowerProfile.PowerSaver ? 0 : PowerProfiles.profile === PowerProfile.Balanced ? 1 : 2
    /// True on a machine with a battery.
    readonly property bool hasBattery: UPower.displayDevice.ready && UPower.displayDevice.isPresent && UPower.displayDevice.type === UPowerDeviceType.Battery
    /// The battery's charge in whole percent, or -1 without a battery.
    readonly property int batteryPercent: root.hasBattery ? Math.round(UPower.displayDevice.percentage * 100) : -1
    /// Internal: the result of the start-up check.
    property bool daemonFound: false

    /// Switches to the profile at `index` in `profileNames`.
    function setProfile(index: int): void {
        const profiles = [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance];
        if (!root.profilesAvailable || index < 0 || index >= root.profileNames.length)
            return;
        console.info(Log.power, "profile " + root.profileNames[index]);
        PowerProfiles.profile = profiles[index];
    }

    // The D-Bus name Quickshell 0.3.2 uses (seen in its binary). busctl comes with systemd.
    Process {
        running: true
        command: ["busctl", "--system", "--no-pager", "status", "org.freedesktop.UPower.PowerProfiles"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: code => {
            root.daemonFound = code === 0;
            if (root.daemonFound)
                console.info(Log.power, "power-profiles-daemon found");
            else
                console.info(Log.power, "no power-profiles-daemon; the profile switch is hidden");
        }
    }
}
