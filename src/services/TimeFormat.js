.pragma library

// TimeFormat: the text of the desktop clock and its date line, as design/Main.dc.html draws
// them ("15.12" and "Sunday · 06 December"). The date's day and month names come from the
// locale passed in, which the shell takes from the system's language (the owner's choice in
// Phase 11a: English names, though the regional formats are Dutch). The 24-hour clock and
// weeks from Monday are fixed, whatever the language. Pure JS, so qmltestrunner can test it.

/** Returns the big clock's text: 24-hour time with a dot, "HH.mm". */
function desktopTime(date) {
    return Qt.formatTime(date, "HH.mm");
}

/**
 * Returns the locale name dates should use: the system's language, from the environment the
 * way POSIX resolves the messages category: LC_ALL, then LC_MESSAGES, then LANG, the first
 * that's set. LC_TIME is left out on purpose, so Dutch regional formats don't make the names
 * Dutch. The encoding and modifier are dropped ("en_US.UTF-8" gives "en_US"). "C" and
 * "POSIX" give "C", Qt's name for that locale (English names). Returns "" when nothing is
 * set, meaning Qt's default.
 */
function localeName(lcAll, lcMessages, lang) {
    const value = [lcAll, lcMessages, lang].find(v => typeof v === "string" && v !== "") || "";
    const name = value.split(".")[0].split("@")[0];
    return name === "POSIX" ? "C" : name;
}

/**
 * Returns the date line in `locale`'s language: "weekday · day month", the day with two
 * digits, such as "Sunday · 06 December". The desktop draws it uppercase.
 */
function dateLine(date, locale) {
    return date.toLocaleDateString(locale, "dddd · dd MMMM");
}
