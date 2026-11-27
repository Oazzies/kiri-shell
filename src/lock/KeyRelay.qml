import QtQuick

// KeyRelay: carries keys from the lock surfaces without a password field (every screen but
// the main one, which show only the wallpaper) to the main screen's field. labwc gives the
// keyboard to one lock surface of its own choosing, and a click moves it, so the keys may
// arrive on any screen; they still type the password. Nothing here keeps or logs a key.
QtObject {
    /// Emitted for each key pressed on a surface without the field: Qt's key code, the text
    /// it types ("" for none) and the modifiers held.
    signal keyPressed(int key, string text, int modifiers)
}
