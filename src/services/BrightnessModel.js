.pragma library

// BrightnessModel: reading ddcutil's output and pacing brightness writes, for
// services/Brightness.qml and services/DdcDisplay.qml, kept apart from Quickshell so
// qmltestrunner can test it. Formats are ddcutil 3.0's (`detect --brief`, `getvcp --brief`).

/**
 * Parses `ddcutil detect --brief` output into [{ bus, connector }], one per monitor that
 * answers DDC/CI, in ddcutil's order. bus is the I2C bus number (for `--bus`), connector the
 * DRM connector without its card ("DP-2"), or "". Monitors ddcutil lists as "Invalid display"
 * don't answer and are left out.
 */
function parseDetect(text) {
    const found = [];
    let current = null;
    for (const line of text.split("\n")) {
        if (/^\S/.test(line)) {
            current = /^Display \d+/.test(line) ? {
                "bus": -1,
                "connector": ""
            } : null;
            if (current)
                found.push(current);
            continue;
        }
        if (!current)
            continue;
        const bus = /^\s+I2C bus:\s+\/dev\/i2c-(\d+)/.exec(line);
        if (bus)
            current.bus = parseInt(bus[1], 10);
        const connector = /^\s+DRM connector:\s+card\d+-(\S+)/.exec(line);
        if (connector)
            current.connector = connector[1];
    }
    return found.filter(d => d.bus >= 0);
}

/**
 * Parses `ddcutil getvcp 10 --brief` output ("VCP 10 C 70 100") into { current, maximum },
 * or null if it isn't that.
 */
function parseGetvcp(text) {
    const m = /^VCP 10 C (\d+) (\d+)\s*$/m.exec(text);
    if (!m)
        return null;
    const maximum = parseInt(m[2], 10);
    return maximum > 0 ? {
        "current": parseInt(m[1], 10),
        "maximum": maximum
    } : null;
}

/** Returns the monitor value for `level` (0 to 1) on a monitor whose maximum is `maximum`. */
function toValue(level, maximum) {
    return Math.round(Math.max(0, Math.min(1, level)) * maximum);
}

/**
 * Asks for `value` to be written to a monitor whose writes are in `slot` ({ busy, pending }).
 * Returns { slot, send }: send is the value to write now, or null if a write is in flight;
 * then the latest value waits in the slot, replacing any that waited before it.
 */
function request(slot, value) {
    if (slot.busy)
        return {
            "slot": {
                "busy": true,
                "pending": value
            },
            "send": null
        };
    return {
        "slot": {
            "busy": true,
            "pending": null
        },
        "send": value
    };
}

/** Called when a write to the monitor whose writes are in `slot` ends: returns { slot, send }. */
function finished(slot) {
    if (slot.pending !== null)
        return {
            "slot": {
                "busy": true,
                "pending": null
            },
            "send": slot.pending
        };
    return {
        "slot": {
            "busy": false,
            "pending": null
        },
        "send": null
    };
}
