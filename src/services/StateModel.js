.pragma library

// StateModel: reads and writes the shell's state file (services/ShellState.qml), kept apart from
// Quickshell so qmltestrunner can test it. The state is what the shell remembers by itself
// between runs, as opposed to the user's settings in config.json: Do Not Disturb and the
// night light switch. A bad file never stops the shell: each problem is reported and its
// value falls back to the default.

/** The state file's format version. */
const VERSION = 1;

/** Returns the state the shell starts with when there is no file: everything off. */
function defaults() {
    return {
        "doNotDisturb": false,
        "nightLight": false
    };
}

/**
 * Parses state file `text`. Returns { state, warnings }, where warnings is a list of
 * { key, reason } for each value that was replaced by its default ("" for the whole file).
 */
function parse(text) {
    const state = defaults();
    const warnings = [];
    let raw;
    try {
        raw = JSON.parse(text);
    } catch (e) {
        warnings.push({
            "key": "",
            "reason": "not valid JSON (" + e.message + "), using defaults"
        });
        return {
            "state": state,
            "warnings": warnings
        };
    }
    if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
        warnings.push({
            "key": "",
            "reason": "not a JSON object, using defaults"
        });
        return {
            "state": state,
            "warnings": warnings
        };
    }
    if (raw.version !== undefined && raw.version !== VERSION)
        warnings.push({
            "key": "version",
            "reason": "unknown version " + JSON.stringify(raw.version) + ", reading it as version " + VERSION
        });
    for (const key of Object.keys(state)) {
        if (raw[key] === undefined)
            continue;
        if (typeof raw[key] === "boolean")
            state[key] = raw[key];
        else
            warnings.push({
                "key": key,
                "reason": "expected true or false, got " + JSON.stringify(raw[key]) + ", using " + state[key]
            });
    }
    return {
        "state": state,
        "warnings": warnings
    };
}

/** Returns the file text for `state`. */
function serialize(state) {
    return JSON.stringify({
        "version": VERSION,
        "doNotDisturb": state.doNotDisturb === true,
        "nightLight": state.nightLight === true
    }, null, 2) + "\n";
}
