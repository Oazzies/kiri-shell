.pragma library

// MenuModel: the rules behind components/Menu.qml's keyboard and layout, kept as plain JS so
// qmltestrunner can test them. A menu entry is a plain object: { text, shortcut, destructive,
// separator, disabled, check, checked, submenu, back } (see Menu.qml).

/** Returns true if the entry at `index` of `items` can be highlighted and chosen. */
function choosable(items, index) {
    return index >= 0 && index < items.length && items[index].separator !== true && items[index].disabled !== true;
}

/**
 * Returns the index `by` steps (+1 or -1) from `current` that can be chosen, wrapping around
 * and skipping separators and disabled entries; `current` if there's none. From -1, +1 gives
 * the first choosable entry and -1 the last.
 */
function step(items, current, by) {
    const n = items.length;
    let next = current < 0 && by < 0 ? n : current;
    for (let i = 0; i < n; i++) {
        next = ((next + by) % n + n) % n;
        if (choosable(items, next))
            return next;
    }
    return current;
}

/** Returns true if some entry draws a checkbox or radio mark, so every label makes room. */
function hasMarks(items) {
    return items.some(e => e.check === "checkbox" || e.check === "radio");
}

/**
 * Returns true if `a` and `b` lay out to the same height: the same number of entries, with
 * separators in the same places. Menu.qml reopens its window when this is false.
 */
function sameShape(a, b) {
    return a.length === b.length && a.every((e, i) => (e.separator === true) === (b[i].separator === true));
}
