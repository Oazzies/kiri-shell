.pragma library

// TrayModel: the tray's rules, kept as plain JS so qmltestrunner can test them. It turns an
// app's menu entries (from Quickshell's QsMenuEntry, copied into plain objects by
// services/Tray.qml) into the entries components/Menu.qml draws, and picks an item's tooltip.

/** QsMenuButtonType values: a plain entry, a checkbox, a radio button. */
const BUTTON_CHECKBOX = 1;
const BUTTON_RADIO = 2;
/** Qt.CheckState: Qt.Checked. A partly checked box is drawn as unchecked. */
const CHECKED = 2;

/**
 * Returns `text` without its mnemonic marks: the D-Bus menu spec marks the access key with
 * "_" ("_Quit") and writes a real underscore as "__".
 */
function label(text) {
    return (text ?? "").replace(/__|_/g, m => m === "__" ? "_" : "");
}

/**
 * Turns one app menu entry { text, isSeparator, enabled, buttonType, checkState,
 * hasChildren } into a Menu.qml entry.
 */
function entry(e) {
    if (e.isSeparator)
        return {
            "separator": true
        };
    return {
        "text": label(e.text),
        "disabled": !e.enabled,
        "check": e.buttonType === BUTTON_CHECKBOX ? "checkbox" : e.buttonType === BUTTON_RADIO ? "radio" : "",
        "checked": e.checkState === CHECKED,
        "submenu": e.hasChildren === true
    };
}

/**
 * Returns the Menu.qml entries for `list`, the app's entries in order. In a submenu
 * (`nested`), a back entry labelled `backText` comes first, so menu index i is app entry
 * i - 1 there.
 */
function entries(list, nested, backText) {
    const mapped = list.map(entry);
    return nested ? [
        {
            "text": backText,
            "back": true
        }
    ].concat(mapped) : mapped;
}

/** Returns the app entry index behind menu entry `index`, or -1 for the back entry. */
function appIndex(index, nested) {
    return nested ? index - 1 : index;
}

/** Returns an item's tooltip: its tooltip title, else its title, else its id. */
function tooltip(tooltipTitle, title, id) {
    return tooltipTitle || title || id || "";
}
