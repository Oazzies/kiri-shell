.pragma library

// ConfigSchema: the pure logic behind Kiri's user config. It holds the defaults, parsing,
// validation and version migration.
// It has no Quickshell imports, so qmltestrunner can unit-test it (ADR 0002). The Config
// service owns file I/O and logging; this module only turns text into a config object and
// a list of warnings, and it never throws.

/** Config format version this build writes defaults for and migrates up to. */
const CURRENT_VERSION = 2;

// Every known leaf key, with its validator and default. Defaults are never colour literals:
// null means "use the theme token" (see docs/config.md).
const SCHEMA = {
    "desktop.sun.visible": {
        "type": "bool",
        "fallback": true
    },
    "desktop.sun.color": {
        "type": "colorOrNull",
        "fallback": null
    },
    "nightLight.from": {
        "type": "clockTime",
        "fallback": "20:00"
    },
    "nightLight.to": {
        "type": "clockTime",
        "fallback": "07:00"
    },
    "nightLight.temperature": {
        "type": "colorTemperature",
        "fallback": 4000
    },
    "updates.command": {
        "type": "command",
        "fallback": ["ghostty", "-e", "arch-update"]
    },
    "updates.interval": {
        "type": "updateHours",
        "fallback": 2
    },
    "motion.reduced": {
        "type": "bool",
        "fallback": false
    },
    "clipboard.maxItems": {
        "type": "clipboardItems",
        "fallback": 100
    },
    "idle.dimAfter": {
        "type": "idleSeconds",
        "fallback": 300
    },
    "idle.lockAfter": {
        "type": "idleSeconds",
        "fallback": 600
    },
    "idle.suspendAfter": {
        "type": "idleSeconds",
        "fallback": 0
    },
    "screens.main": {
        "type": "screenName",
        "fallback": ""
    },
    "icons.style": {
        "type": "iconStyle",
        "fallback": "kiri"
    },
    "icons.apps": {
        "type": "iconOverrides",
        "fallback": {}
    },
    "bar.metrics": {
        "type": "metrics",
        "fallback": ["cpu", "ram", "gpu", "disk"]
    }
};

// Migrations from version N to N+1, keyed by N. Each takes a plain object and the warnings
// list, and returns a new object; the input is left as it is.
const MIGRATIONS = {
    // Version 2 (Phase 9): the dock's pins moved from dock.pinned to the shell's state file,
    // set from the dock's menu, so the key is dropped, with a warning telling the user why.
    "1": (obj, warnings) => {
        if (!isPlainObject(obj.dock) || !hasOwn(obj.dock, "pinned"))
            return obj;
        warnings.push(warning("dock.pinned", "no longer read: pin apps from the dock's right-click menu instead; ignored"));
        const next = copyOwn(obj);
        const dock = copyOwn(obj.dock);
        delete dock.pinned;
        if (Object.keys(dock).length > 0)
            next.dock = dock;
        else
            delete next.dock;
        return next;
    }
};

const COLOR_PATTERN = /^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;
const CLOCK_TIME_PATTERN = /^(?:[01][0-9]|2[0-3]):[0-5][0-9]$/;
// The night light's warmth, in kelvin. Its daytime colour is 6500 K (wlsunset's default),
// and the night one must be warmer.
const TEMPERATURE_MIN = 1000;
const TEMPERATURE_MAX = 6000;
// How often updates are checked, in whole hours. checkupdates downloads the package
// databases each time, so not more often than hourly.
const UPDATE_HOURS_MIN = 1;
const UPDATE_HOURS_MAX = 24;
// How many clipboard entries cliphist keeps. 750 is cliphist's own default.
const CLIPBOARD_ITEMS_MIN = 10;
const CLIPBOARD_ITEMS_MAX = 750;
// Idle timeouts, in whole seconds; 0 turns that step off. At most a day.
const IDLE_SECONDS_MAX = 86400;
// An icon override: "letters", an icon theme name, or an absolute path to an SVG or PNG.
const ICON_NAME_PATTERN = /^[A-Za-z0-9][A-Za-z0-9._+-]*$/;
const ICON_FILE_PATTERN = /^\/.+\.(?:svg|png)$/i;
// The system metrics the bar can show (services/SystemStatsModel.js).
const METRIC_NAMES = ["cpu", "ram", "gpu", "disk"];
// Some editors save UTF-8 with a byte order mark, which JSON.parse rejects.
const BYTE_ORDER_MARK = "\uFEFF";

/** Returns a fresh copy of the default config. */
function defaults() {
    const config = {
        "version": CURRENT_VERSION
    };
    for (const key of Object.keys(SCHEMA))
        setPath(config, key, copyValue(SCHEMA[key].fallback));
    return config;
}

/**
 * Parses config file text. It returns { config, warnings }, where warnings are
 * { key, reason } objects. An empty key means the whole file. It never throws. An empty
 * file is no settings, not a problem: editors that save by truncating first show the shell
 * an empty file for a moment.
 */
function parse(text) {
    try {
        if (typeof text !== "string" || text.trim() === "")
            return result(defaults(), []);
        const body = text.startsWith(BYTE_ORDER_MARK) ? text.slice(BYTE_ORDER_MARK.length) : text;
        let raw;
        try {
            raw = JSON.parse(body);
        } catch (e) {
            return result(defaults(), [warning("", "not valid JSON (" + e.message + "), using defaults")]);
        }
        return fromObject(raw);
    } catch (e) {
        // A bug here must not take the shell down; report it and fall back.
        return result(defaults(), [warning("", "internal error while reading config (" + e + "), using defaults")]);
    }
}

/**
 * Validates an already-parsed value and returns { config, warnings }.
 * Migrates older versions first. It never throws.
 */
function fromObject(raw) {
    const warnings = [];
    if (!isPlainObject(raw))
        return result(defaults(), [warning("", "top level must be a JSON object, using defaults")]);
    const migrated = migrate(raw, warnings);
    const config = defaults();
    for (const key of Object.keys(SCHEMA)) {
        const found = getPath(migrated, key);
        if (!found.present)
            continue;
        if (SCHEMA[key].type === "iconOverrides") {
            // Checked entry by entry, so one typo doesn't drop the others.
            setPath(config, key, iconOverrides(key, found.value, warnings));
            continue;
        }
        const reason = check(SCHEMA[key].type, found.value);
        if (reason === "")
            setPath(config, key, copyValue(found.value));
        else
            warnings.push(warning(key, reason + ", using default"));
    }
    // A schedule that starts when it ends is empty.
    if (config.nightLight.from === config.nightLight.to) {
        warnings.push(warning("nightLight.to", "is the same time as nightLight.from, using the default times"));
        config.nightLight.from = SCHEMA["nightLight.from"].fallback;
        config.nightLight.to = SCHEMA["nightLight.to"].fallback;
    }
    collectUnknown(migrated, "", warnings);
    return result(config, warnings);
}

/**
 * Brings a parsed config object up to CURRENT_VERSION. It appends any problems to
 * `warnings` and returns the migrated object. The input is not modified.
 */
function migrate(raw, warnings) {
    let obj = copyOwn(raw);
    let version = obj.version;
    if (version === undefined) {
        warnings.push(warning("version", "missing, assuming " + CURRENT_VERSION));
        version = CURRENT_VERSION;
    } else if (!Number.isInteger(version) || version < 1) {
        warnings.push(warning("version", "must be a whole number of at least 1, got " + describe(version) + "; assuming " + CURRENT_VERSION));
        version = CURRENT_VERSION;
    } else if (version > CURRENT_VERSION) {
        warnings.push(warning("version", "is " + version + ", newer than this shell understands (" + CURRENT_VERSION + "); reading known keys only"));
        version = CURRENT_VERSION;
    }
    while (version < CURRENT_VERSION) {
        const step = hasOwn(MIGRATIONS, version) ? MIGRATIONS[version] : undefined;
        if (typeof step !== "function") {
            warnings.push(warning("version", "no migration from version " + version + ", reading known keys only"));
            break;
        }
        obj = step(obj, warnings);
        version += 1;
    }
    obj.version = CURRENT_VERSION;
    return obj;
}

/** Returns "" if `value` fits schema type `type`, otherwise a reason it doesn't. */
function check(type, value) {
    switch (type) {
    case "bool":
        return typeof value === "boolean" ? "" : "expected true or false, got " + describe(value);
    case "colorOrNull":
        if (value === null)
            return "";
        if (typeof value === "string" && COLOR_PATTERN.test(value))
            return "";
        return "expected a colour like \"#RRGGBB\" or \"#AARRGGBB\", or null, got " + describe(value);
    case "clockTime":
        return typeof value === "string" && CLOCK_TIME_PATTERN.test(value) ? "" : "expected a 24-hour time like \"20:00\", got " + describe(value);
    case "colorTemperature":
        if (Number.isInteger(value) && value >= TEMPERATURE_MIN && value <= TEMPERATURE_MAX)
            return "";
        return "expected a whole number of kelvin from " + TEMPERATURE_MIN + " to " + TEMPERATURE_MAX + ", got " + describe(value);
    case "command":
        if (Array.isArray(value) && value.length > 0 && value.every(w => typeof w === "string" && w !== ""))
            return "";
        return "expected a program and its arguments, like [\"alacritty\", \"-e\", \"arch-update\"], got " + describe(value);
    case "updateHours":
        if (Number.isInteger(value) && value >= UPDATE_HOURS_MIN && value <= UPDATE_HOURS_MAX)
            return "";
        return "expected a whole number of hours from " + UPDATE_HOURS_MIN + " to " + UPDATE_HOURS_MAX + ", got " + describe(value);
    case "clipboardItems":
        if (Number.isInteger(value) && value >= CLIPBOARD_ITEMS_MIN && value <= CLIPBOARD_ITEMS_MAX)
            return "";
        return "expected a whole number of entries from " + CLIPBOARD_ITEMS_MIN + " to " + CLIPBOARD_ITEMS_MAX + ", got " + describe(value);
    case "screenName":
        return typeof value === "string" ? "" : "expected a connector name like \"DP-3\" or a monitor model, or \"\" for the leftmost screen, got " + describe(value);
    case "iconStyle":
        return value === "kiri" || value === "apps" ? "" : "expected \"kiri\" (logos in Kiri's style) or \"apps\" (the apps' own icons), got " + describe(value);
    case "metrics":
        if (Array.isArray(value) && value.every((m, i) => METRIC_NAMES.includes(m) && value.indexOf(m) === i))
            return "";
        return "expected a list of \"cpu\", \"ram\", \"gpu\" and \"disk\", each at most once, or [] for none, got " + describe(value);
    case "idleSeconds":
        if (Number.isInteger(value) && value >= 0 && value <= IDLE_SECONDS_MAX)
            return "";
        return "expected a whole number of seconds from 0 (never) to " + IDLE_SECONDS_MAX + ", got " + describe(value);
    default:
        return "unknown schema type " + type;
    }
}

/**
 * Returns the valid entries of an icons.apps map, keyed by desktop ID without ".desktop",
 * and appends a warning for each invalid one (or for a value that isn't a map).
 */
function iconOverrides(key, value, warnings) {
    const out = {};
    if (!isPlainObject(value)) {
        warnings.push(warning(key, "expected a map of app IDs to \"letters\", an icon name or an SVG or PNG file, got " + describe(value) + ", using none"));
        return out;
    }
    for (const app of Object.keys(value)) {
        const id = app.endsWith(".desktop") ? app.slice(0, -".desktop".length) : app;
        const icon = value[app];
        let reason = "";
        if (id === "")
            reason = "needs an app ID";
        else if (typeof icon !== "string" || !(icon === "letters" || ICON_NAME_PATTERN.test(icon) || ICON_FILE_PATTERN.test(icon)))
            reason = "expected \"letters\", an icon name or the absolute path of an SVG or PNG file, got " + describe(icon);
        if (reason !== "") {
            warnings.push(warning(key + "[" + describe(app) + "]", reason + "; ignored"));
            continue;
        }
        Object.defineProperty(out, id, {
            "value": icon,
            "writable": true,
            "enumerable": true,
            "configurable": true
        });
    }
    return out;
}

/** Returns a copy of a list or map value, so callers can't change the shared fallback or the input. */
function copyValue(value) {
    if (Array.isArray(value))
        return value.slice();
    return isPlainObject(value) ? copyOwn(value) : value;
}

/**
 * Appends a warning for every key under `obj` (path `prefix`) that the schema doesn't know,
 * so typos are visible instead of silently ignored.
 */
function collectUnknown(obj, prefix, warnings) {
    for (const name of Object.keys(obj)) {
        const key = prefix === "" ? name : prefix + "." + name;
        if (key === "version" || hasOwn(SCHEMA, key))
            continue;
        if (isKnownBranch(key) && isPlainObject(obj[name])) {
            collectUnknown(obj[name], key, warnings);
            continue;
        }
        if (isKnownBranch(key))
            warnings.push(warning(key, "must be an object, got " + describe(obj[name]) + "; ignored"));
        else
            warnings.push(warning(key, "unknown key, ignored"));
    }
}

/** Whether `key` is an object on the path to at least one schema key (e.g. "desktop"). */
function isKnownBranch(key) {
    const prefix = key + ".";
    return Object.keys(SCHEMA).some(known => known.startsWith(prefix));
}

/** Looks up dotted `key` in `obj`; returns { present, value }, following own properties only. */
function getPath(obj, key) {
    let node = obj;
    for (const part of key.split(".")) {
        if (!isPlainObject(node) || !hasOwn(node, part))
            return {
                "present": false,
                "value": undefined
            };
        node = node[part];
    }
    return {
        "present": true,
        "value": node
    };
}

/** Sets dotted `key` in `obj` to `value`, creating intermediate objects as needed. */
function setPath(obj, key, value) {
    const parts = key.split(".");
    let node = obj;
    for (let i = 0; i < parts.length - 1; i++) {
        if (!isPlainObject(node[parts[i]]))
            node[parts[i]] = {};
        node = node[parts[i]];
    }
    node[parts[parts.length - 1]] = value;
}

/**
 * Returns a shallow copy of `obj`'s own enumerable properties. It defines them rather than
 * assigning them, so keys like "__proto__" stay plain data instead of reaching
 * Object.prototype setters. (Qt's JS engine has no Object.fromEntries.)
 */
function copyOwn(obj) {
    const copy = {};
    for (const key of Object.keys(obj))
        Object.defineProperty(copy, key, {
            "value": obj[key],
            "writable": true,
            "enumerable": true,
            "configurable": true
        });
    return copy;
}

/** Whether `obj` has its own property `key`, ignoring anything on Object.prototype. */
function hasOwn(obj, key) {
    return Object.prototype.hasOwnProperty.call(obj, key);
}

/** Whether `value` is a JSON object (not null, not an array). */
function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

/** Returns `value` as short JSON text for warning messages. */
function describe(value) {
    if (value === undefined)
        return "nothing";
    try {
        return JSON.stringify(value);
    } catch (e) {
        return String(value);
    }
}

/** Builds a { key, reason } warning. */
function warning(key, reason) {
    return {
        "key": key,
        "reason": reason
    };
}

/** Builds the { config, warnings } result returned by parse() and fromObject(). */
function result(config, warnings) {
    return {
        "config": config,
        "warnings": warnings
    };
}
