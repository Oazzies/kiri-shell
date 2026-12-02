pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// AppIcons: app icons in Kiri's style (ADR 0010). An app keeps its own logo, drawn as one ink
// shape with the logo cut out; scripts/kiri-icons converts each icon once, into one image per
// colour theme, and keeps them in a cache folder. Surfaces ask url() for an icon; the first
// time an icon is asked for, the request is queued and "" comes back, and the binding updates
// when the converter answers. Requests are sent in batches, one run at a time, and nothing
// runs while no new icon is asked for. config icons.apps (Config.iconOverrides) gives an app
// another icon or its initials. Without a converter (KIRI_ICONS unset, or it can't run),
// `available` is false and surfaces show the apps' own icons as they are.
Singleton {
    id: root

    /// The converter, scripts/kiri-icons: KIRI_ICONS (set by the install, and to the
    /// repo's script in test sessions), or "" in a session without one.
    readonly property string command: Quickshell.env("KIRI_ICONS") ?? ""
    /// The folder converted icons are kept in: KIRI_ICON_CACHE, else
    /// $XDG_CACHE_HOME/kiri-shell/icons.
    readonly property string cache: root.resolveCache()
    /// True while icons can be converted; false shows the apps' own icons instead.
    readonly property bool available: root.command !== "" && !root.broken
    /// Internal: the answers by request key: {Kiri, Dusk, how}, or {failed: true}. Replaced,
    /// never changed in place, so bindings that read it update.
    property var results: ({})
    /// Internal: true once the converter couldn't run at all.
    property bool broken: false
    /// Internal: requests waiting to be sent, by key. Changed in place: nothing binds to it.
    property var queued: ({})
    /// Internal: every key ever queued, so a request is sent once.
    property var asked: ({})
    /// Internal: answers read but not yet in `results` (applied together, see applyAnswers).
    property var answers: ({})
    /// Everything the converter needs from the design, as kiri-icons' --style takes it.
    readonly property string style: JSON.stringify({
        "size": Tokens.appIconFileSize,
        "grid": Tokens.appIconGrid,
        "ink": {
            "Kiri": root.hex(Tokens.inkKiri),
            "Dusk": root.hex(Tokens.inkDusk)
        },
        "font": Tokens.fontUi,
        "fontWeight": Tokens.appIconLetterWeight,
        "letterSize": [Tokens.appIconLetterOne, Tokens.appIconLetterTwo],
        "containers": {
            "circle": {
                "path": Tokens.appIconCircle,
                "glyph": Array.from(Tokens.appIconCircleGlyph)
            },
            "screen": {
                "path": Tokens.appIconScreen,
                "glyph": Array.from(Tokens.appIconScreenGlyph)
            },
            "page": {
                "path": Tokens.appIconPage,
                "cut": Tokens.appIconPageFold,
                "glyph": Array.from(Tokens.appIconPageGlyph)
            },
            "tool": {
                "path": Tokens.appIconTool,
                "glyph": Array.from(Tokens.appIconToolGlyph)
            }
        }
    })

    // At most this many requests go to one run, so its command line stays short and the
    // first icons appear while the rest convert.
    readonly property int batchSize: 24

    /// Returns the file URL of the icon for an app in the current colour theme, or "" while
    /// it's being made or when it can't be (the caller shows the generic app glyph).
    /// `source` is the icon (a theme name, a path, or an image:// or file:// URL), `appId`
    /// the desktop ID (for icons.apps), `name` and `categories` pick the initials and their
    /// shape when the icon can't be converted.
    function url(source: string, appId: string, name: string, categories: list<string>): string {
        const request = root.requestFor(source, appId, name, Array.from(categories));
        if (request === null)
            return "";
        const key = root.keyOf(request);
        const answer = root.results[key];
        if (answer === undefined) {
            root.ask(key, request);
            return "";
        }
        if (answer.failed)
            return "";
        return "file://" + (Tokens.dusk ? answer.Dusk : answer.Kiri);
    }

    /// Returns the converter's answer for an icon, as url() takes it: {Kiri, Dusk, how} with
    /// the two files and how it was made, {failed: true}, or null when there's none yet.
    /// Asks for nothing (the tests read it).
    function answer(source: string, appId: string, name: string, categories: list<string>): var {
        const request = root.requestFor(source, appId, name, Array.from(categories));
        return request === null ? null : (root.results[root.keyOf(request)] ?? null);
    }

    // Returns the key a request is known by: what it's made from.
    function keyOf(request: var): string {
        return JSON.stringify([request.source, request.name, request.categories, request.letters]);
    }

    /// Returns what to ask kiri-icons for: {source, name, categories, letters}, or null when
    /// there's nothing to draw (no icon and no name).
    function requestFor(source: string, appId: string, name: string, categories: var): var {
        const overrides = Config.iconOverrides;
        const fix = appId !== "" && Object.prototype.hasOwnProperty.call(overrides, appId) ? overrides[appId] : "";
        const icon = fix !== "" && fix !== "letters" ? fix : root.plainSource(source);
        const letters = fix === "letters" || icon === "";
        if (letters && name === "")
            return null;
        return {
            "source": letters ? "" : icon,
            "name": name,
            "categories": categories,
            "letters": letters
        };
    }

    /// Returns `source` as kiri-icons takes it (an icon name or an absolute path), or "" for
    /// an image it can't read (a picture an app sends over D-Bus, which gets initials).
    function plainSource(source: string): string {
        if (source.startsWith("image://icon/"))
            return source.slice("image://icon/".length).split("?")[0];
        if (source.startsWith("file://"))
            return decodeURIComponent(source.slice("file://".length));
        return source.includes("://") ? "" : source;
    }

    /// Returns `c` as "#rrggbb".
    function hex(c: color): string {
        return c.toString().slice(0, 7);
    }

    /// Returns the cache folder: KIRI_ICON_CACHE, else $XDG_CACHE_HOME/kiri-shell/icons.
    function resolveCache(): string {
        const override = Quickshell.env("KIRI_ICON_CACHE");
        if (override)
            return override;
        // The XDG spec says to ignore a relative XDG_CACHE_HOME.
        const xdg = Quickshell.env("XDG_CACHE_HOME");
        const base = (xdg && xdg.startsWith("/")) ? xdg : Quickshell.env("HOME") + "/.cache";
        return base + "/kiri-shell/icons";
    }

    // Queues a request; it's sent on the next turn of the event loop, with the others asked
    // for meanwhile.
    function ask(key: string, request: var): void {
        if (!root.available || Object.prototype.hasOwnProperty.call(root.asked, key))
            return;
        root.asked[key] = true;
        root.queued[key] = request;
        Qt.callLater(root.send);
    }

    // Sends the next batch of queued requests, unless a run is going (its end sends more).
    function send(): void {
        if (runner.running || !root.available)
            return;
        const keys = Object.keys(root.queued).slice(0, root.batchSize);
        if (keys.length === 0)
            return;
        const requests = keys.map(key => {
            const r = root.queued[key];
            delete root.queued[key];
            return JSON.stringify({
                "key": key,
                "source": r.source,
                "name": r.name,
                "categories": r.categories,
                "letters": r.letters
            });
        });
        runner.keys = keys;
        // Through sh, so a missing converter is an exit code (127), not a start failure.
        runner.command = ["sh", "-c", "[ -x \"$1\" ] || exit 127; exec \"$@\"", "sh", root.command, "render", "--cache", root.cache, "--style", root.style].concat(requests);
        runner.running = true;
    }

    // Moves the answers read so far into `results` at once, so the icons that wait on them
    // update together rather than once per line.
    function applyAnswers(): void {
        const keys = Object.keys(root.answers);
        if (keys.length === 0)
            return;
        const next = Object.assign({}, root.results);
        for (const key of keys)
            next[key] = root.answers[key];
        root.answers = {};
        root.results = next;
    }

    Component.onCompleted: {
        if (root.command === "")
            console.info(Log.icons, "no KIRI_ICONS; apps show their own icons in this session");
    }

    Process {
        id: runner

        /// The keys this run was asked for.
        property list<string> keys: []

        stdout: SplitParser {
            onRead: line => {
                let answer;
                try {
                    answer = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (typeof answer?.key !== "string" || !runner.keys.includes(answer.key))
                    return;
                root.answers[answer.key] = answer.error === undefined && answer.files ? {
                    "Kiri": answer.files.Kiri,
                    "Dusk": answer.files.Dusk,
                    "how": answer.how
                } : {
                    "failed": true
                };
                Qt.callLater(root.applyAnswers);
            }
        }
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            const answered = runner.keys.filter(key => Object.prototype.hasOwnProperty.call(root.answers, key) || Object.prototype.hasOwnProperty.call(root.results, key));
            // An answer for none of the batch and a failed exit: the converter can't run at
            // all (missing, or rsvg-convert missing). Apps show their own icons from now on.
            if (code !== 0 && answered.length === 0) {
                root.broken = true;
                const reason = code === 127 ? "kiri-icons is missing (" + root.command + ")" : (errors.text.trim().split("\n").pop() || "kiri-icons exited (" + code + ")");
                console.warn(Log.icons, "app icons can't be converted, showing the apps' own: " + reason);
                Notifications.post(qsTr("App icons can't be drawn in Kiri's style"), reason, "app");
                return;
            }
            if (code !== 0)
                console.warn(Log.icons, (runner.keys.length - answered.length) + " of " + runner.keys.length + " icon(s) not converted: " + (errors.text.trim().split("\n").pop() || "kiri-icons exited (" + code + ")"));
            for (const key of runner.keys)
                if (!answered.includes(key))
                    root.answers[key] = {
                        "failed": true
                    };
            root.applyAnswers();
            root.send();
        }
    }
}
