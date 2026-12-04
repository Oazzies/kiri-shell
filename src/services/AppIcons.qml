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
// another icon or its initials. The app icon style (the quick settings switch, else config
// icons.style) can show the apps' own icons instead, and then nothing is converted. Without
// a converter (KIRI_ICONS unset, or it can't work), `available` is false and surfaces show
// the apps' own icons as they are; a converter that couldn't work is checked again now and
// then, and icons are converted once it can. The converter runs at the lowest CPU and disk
// priority, so a game never waits on it.
Singleton {
    id: root

    /// The converter, scripts/kiri-icons: KIRI_ICONS (set by the install, and to the
    /// repo's script in test sessions), or "" in a session without one.
    readonly property string command: Quickshell.env("KIRI_ICONS") ?? ""
    /// The folder converted icons are kept in: KIRI_ICON_CACHE, else
    /// $XDG_CACHE_HOME/kiri-shell/icons.
    readonly property string cache: root.resolveCache()
    /// True while icons can be converted.
    readonly property bool available: root.command !== "" && !root.broken
    /// True while surfaces show converted icons: Kiri's style is chosen and icons can be
    /// converted. False shows the apps' own icons, and nothing is converted.
    readonly property bool converting: root.available && root.kiriStyle
    /// True while Kiri's icon style is chosen (the quick settings switch, else config
    /// icons.style), false for the apps' own icons.
    readonly property bool kiriStyle: (ShellState.appIconStyle !== "" ? ShellState.appIconStyle : Config.iconStyle) === "kiri"
    /// Internal: the answers by request key: {Kiri, Dusk, how}, or {failed: true}. Replaced,
    /// never changed in place, so bindings that read it update.
    property var results: ({})
    /// Internal: config icons.style as last read, so a change to it (the file edited) wins
    /// over the quick settings switch; "" before the first read.
    property string seenConfigStyle: ""
    /// Internal: true while the converter can't work at all (see `retry`).
    property bool broken: false
    /// Internal: how long until the converter is checked again, while it's broken.
    property int retryDelay: Tokens.appIconRetryFirst
    /// Internal: keys whose image couldn't be loaded and were asked for again, once each.
    property var reloaded: ({})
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
        return root.fileUrl(Tokens.dusk ? answer.Dusk : answer.Kiri);
    }

    /// Chooses the app icon style, "kiri" or "apps", and remembers it (the quick settings
    /// switch). It applies until config icons.style changes.
    function setStyle(style: string): void {
        ShellState.setAppIconStyle(style);
        console.info(Log.icons, "app icon style: " + style);
    }

    /// Asks again for the icon shown at `url`, once, when its image can't be loaded: the
    /// cache folder was emptied while the shell ran. AppIcon calls it on an image error.
    function reload(url: string): void {
        for (const key of Object.keys(root.results)) {
            const answer = root.results[key];
            if (answer.failed || (root.fileUrl(answer.Kiri) !== url && root.fileUrl(answer.Dusk) !== url))
                continue;
            if (root.reloaded[key])
                return;
            root.reloaded[key] = true;
            const next = Object.assign({}, root.results);
            delete next[key];
            delete root.asked[key];
            root.results = next;
            console.info(Log.icons, "an icon file went missing; making it again");
            return;
        }
    }

    /// Returns the file URL for an absolute path, each part encoded (a # or % in a folder
    /// name would otherwise end or garble the URL).
    function fileUrl(path: string): string {
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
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
        return JSON.stringify([request.source, request.dir, request.name, request.categories, request.letters]);
    }

    /// Returns what to ask kiri-icons for: {source, dir, name, categories, letters}, or null
    /// when there's nothing to draw (no icon and no name).
    function requestFor(source: string, appId: string, name: string, categories: var): var {
        const overrides = Config.iconOverrides;
        const fix = appId !== "" && Object.prototype.hasOwnProperty.call(overrides, appId) ? overrides[appId] : "";
        const icon = fix !== "" && fix !== "letters" ? fix : root.plainSource(source);
        const letters = fix === "letters" || icon === "";
        if (letters && name === "")
            return null;
        return {
            "source": letters ? "" : icon,
            "dir": letters || fix !== "" ? "" : root.folderOf(source),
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
            return root.decoded(source.slice("file://".length));
        return source.includes("://") ? "" : source;
    }

    /// Returns the folder a tray icon name comes with (image://icon/NAME?path=DIR, from apps
    /// that ship their icons in their own folder), or "".
    function folderOf(source: string): string {
        if (!source.startsWith("image://icon/"))
            return "";
        const query = source.split("?")[1] ?? "";
        const pair = query.split("&").find(p => p.startsWith("path="));
        return pair ? root.decoded(pair.slice("path=".length)) : "";
    }

    // Returns `text` URL-decoded, or "" if it isn't valid (an app can send any URL, and this
    // runs inside AppIcon's binding, which must not throw).
    function decoded(text: string): string {
        try {
            return decodeURIComponent(text);
        } catch (e) {
            return "";
        }
    }

    /// Returns `c` as "#rrggbb", ignoring its alpha.
    function hex(c: color): string {
        return "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("");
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
                "dir": r.dir,
                "name": r.name,
                "categories": r.categories,
                "letters": r.letters
            });
        });
        runner.keys = keys;
        runner.command = root.wrapped([root.command, "render", "--cache", root.cache, "--style", root.style].concat(requests));
        runner.running = true;
    }

    // Returns `command` run through sh, so a missing converter is an exit code (127), not a
    // start failure, at the lowest CPU and disk priority.
    function wrapped(command: list<string>): list<string> {
        return ["sh", "-c", "[ -x \"$1\" ] || exit 127; if command -v ionice >/dev/null; then set -- ionice -c 3 \"$@\"; fi; exec nice -n 19 \"$@\"", "sh"].concat(command);
    }

    // Asks again for every icon that has no answer yet, once the converter works again.
    function recover(): void {
        root.broken = false;
        root.retryDelay = Tokens.appIconRetryFirst;
        const asked = {};
        for (const key of Object.keys(root.results))
            asked[key] = true;
        root.asked = asked;
        // url() asks again as the bindings re-read `results`.
        root.results = Object.assign({}, root.results);
        console.info(Log.icons, "app icons can be converted again");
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

    Connections {
        target: Config

        function onReloaded(): void {
            if (root.seenConfigStyle !== "" && Config.iconStyle !== root.seenConfigStyle) {
                console.info(Log.icons, "app icon style from the config: " + Config.iconStyle);
                ShellState.setAppIconStyle("");
            }
            root.seenConfigStyle = Config.iconStyle;
        }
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
            // 127: the converter (or python3) can't start; 2: it doesn't take these
            // arguments (an older copy); 3: it can't work (kiri-icons' CANT_WORK: no
            // rsvg-convert, or the cache can't be written). Apps show their own icons until
            // a check passes. The batch's requests are asked again then.
            if (code === 127 || code === 2 || code === 3) {
                root.broken = true;
                const reason = code === 127 ? "kiri-icons can't start (" + root.command + ")" : (errors.text.trim().split("\n").pop() || "kiri-icons exited (" + code + ")");
                for (const key of runner.keys)
                    delete root.asked[key];
                console.warn(Log.icons, "app icons can't be converted, showing the apps' own: " + reason);
                Notifications.post(qsTr("App icons can't be drawn in Kiri's style"), reason, "app");
                retry.interval = root.retryDelay;
                retry.start();
                return;
            }
            // Only a count: the converter's error lines are about the request, and the
            // request names the app (a tray app's title).
            if (code !== 0)
                console.warn(Log.icons, (runner.keys.length - answered.length) + " of " + runner.keys.length + " icon(s) not converted (kiri-icons exited " + code + ")");
            for (const key of runner.keys)
                if (!answered.includes(key))
                    root.answers[key] = {
                        "failed": true
                    };
            root.applyAnswers();
            root.send();
        }
    }

    // While the converter can't work: checks it again after `retryDelay`, doubling the wait
    // each time it still can't, so it recovers without a restart once rsvg-convert is back
    // or the cache can be written. Stopped otherwise.
    Timer {
        id: retry

        onTriggered: {
            probe.command = root.wrapped([root.command, "check", "--cache", root.cache]);
            probe.running = true;
        }
    }

    Process {
        id: probe

        stderr: StdioCollector {
            id: probeErrors
        }
        onExited: code => {
            if (code === 0) {
                root.recover();
                return;
            }
            console.debug(Log.icons, "the converter still can't work (" + code + "): " + probeErrors.text.trim().split("\n").pop());
            root.retryDelay = Math.min(root.retryDelay * 2, Tokens.appIconRetryLast);
            retry.interval = root.retryDelay;
            retry.start();
        }
    }
}
