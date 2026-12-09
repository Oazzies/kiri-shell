.pragma library
.import "ConfigSchema.js" as Schema

// ConfigEdit: changes one key in the text of the user's config file, for the Settings window
// (ADR 0011). Everything else in the file stays: other keys, unknown keys, even invalid
// values, in their order; a new key goes at the end of its object. Only the formatting is
// normalised (two-space indentation). A file that doesn't hold a JSON object is never
// changed: the edit is refused with the reason, for the user to fix the file first. An
// older file is migrated first, as reading it would be, so the new key isn't migrated
// again. Pure JS, so qmltestrunner can test it.

/**
 * Returns { text, error, changed }: the file's new text with `key` (dotted, such as
 * "desktop.sun.visible") set to `value`, or error set (text "") if the file can't be
 * changed, worded to follow "The config file": "isn't valid JSON (…)". `text` is the file's
 * current text, or null if there's no file.
 */
function set(text, key, value) {
    return edit(text, obj => setIn(obj, key.split("."), JSON.parse(JSON.stringify(value))));
}

/**
 * Returns { text, error, changed } as set() does, with `key` removed, so its default
 * applies. Objects left empty by the removal go too.
 */
function reset(text, key) {
    return edit(text, obj => removeIn(obj, key.split(".")));
}

/** Reads `text`, applies `change` (which returns "" or a reason) and writes it back. */
function edit(text, change) {
    const read = readObject(text);
    if (read.error !== "")
        return outcome("", read.error, false);
    let obj = read.object;
    // A newer Kiri's file may lay keys out differently: writing this one's layout into it
    // would mix the two.
    if (Number.isInteger(obj.version) && obj.version > Schema.CURRENT_VERSION)
        return outcome("", "is for a newer Kiri (version " + obj.version + "), so this one won't change it", false);
    if (Number.isInteger(obj.version) && obj.version < Schema.CURRENT_VERSION)
        obj = Schema.migrate(obj, []);
    const before = JSON.stringify(obj);
    const problem = change(obj);
    if (problem !== "")
        return outcome("", problem, false);
    if (!Object.prototype.hasOwnProperty.call(obj, "version"))
        obj = Object.assign({
            "version": Schema.CURRENT_VERSION
        }, obj);
    const changed = JSON.stringify(obj) !== before;
    return outcome(JSON.stringify(obj, null, 2) + "\n", "", changed);
}

/** Returns { object, error }: the file's top-level object, or why there isn't one. */
function readObject(text) {
    if (text === null || text === undefined || String(text).trim() === "")
        return {
            "object": {},
            "error": ""
        };
    const body = String(text).replace(/^﻿/, "");
    let parsed;
    try {
        parsed = JSON.parse(body);
    } catch (e) {
        return {
            "object": null,
            "error": "isn't valid JSON (" + e.message + ")"
        };
    }
    if (!isPlainObject(parsed))
        return {
            "object": null,
            "error": "isn't a JSON object at its top level"
        };
    return {
        "object": parsed,
        "error": ""
    };
}

/** Sets `parts` (a key split at dots) in `obj`, making objects on the way. */
function setIn(obj, parts, value) {
    let at = obj;
    for (let i = 0; i < parts.length - 1; i++) {
        const part = parts[i];
        if (!Object.prototype.hasOwnProperty.call(at, part))
            at[part] = {};
        else if (!isPlainObject(at[part]))
            return "has " + parts.slice(0, i + 1).join(".") + ", which isn't an object, where " + parts.join(".") + " would go";
        at = at[part];
    }
    at[parts[parts.length - 1]] = value;
    return "";
}

/** Removes `parts` from `obj`, and the objects on its path that end up empty. */
function removeIn(obj, parts) {
    const path = [obj];
    for (let i = 0; i < parts.length - 1; i++) {
        const next = path[i][parts[i]];
        if (!isPlainObject(next))
            return "";
        path.push(next);
    }
    delete path[path.length - 1][parts[parts.length - 1]];
    for (let i = path.length - 1; i > 0; i--) {
        if (Object.keys(path[i]).length > 0)
            break;
        delete path[i - 1][parts[i - 1]];
    }
    return "";
}

function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

function outcome(text, error, changed) {
    return {
        "text": text,
        "error": error,
        "changed": changed
    };
}
