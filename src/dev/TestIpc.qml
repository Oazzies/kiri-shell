import QtQuick
import Quickshell
import Quickshell.Io
import "../services/ClipboardModel.js" as ClipboardModel
import qs.services
import qs.theme

// TestIpc: lets scripts/test-ui drive the shell without a pointer, which headless tests
// don't have. It calls the same service functions the dock and bar call on a click, and
// reports state as JSON. shell.qml creates it only when KIRI_DEV_TEST=1; a normal session
// never has it. Use: `qs ipc call test <function> [args]`.
Scope {
    id: root

    /// How many volume or mute changes the audio service has reported. On a wrapper rather
    /// than the handler: IpcHandler warns about any signal of its own, property changes
    /// included.
    property int audioChanges: 0
    /// The button pressed on the test card (postTestCard), or "".
    property string cardPressed: ""

    Component.onCompleted: Audio.levelChanged.connect(() => root.audioChanges++)

    IpcHandler {
        target: "test"

        /// Returns the motion tokens as JSON: { reduced, quick, drop, scale, move }.
        function motion(): string {
            return JSON.stringify({
                "reduced": Tokens.reducedMotion,
                "quick": Tokens.durationQuick,
                "drop": Tokens.motionPopupDrop,
                "scale": Tokens.motionScaleFrom,
                "move": Tokens.durationMove
            });
        }

        /// Returns the dock items as JSON: [{ key, pinned, windows, focused, icon, iconHow }],
        /// icon being the converted icon file shown in the current theme ("" while there's
        /// none) and iconHow how kiri-icons made it.
        function dock(): string {
            return JSON.stringify(Apps.dockItems.map(item => {
                const e = Apps.entry(item.app);
                // As DockItem asks for it.
                const answer = AppIcons.answer(e?.icon ?? "", e?.id ?? "", e?.name ?? item.app, e?.categories ?? []);
                return {
                    "key": item.key,
                    "pinned": item.pinned,
                    "windows": item.windows.length,
                    "focused": item.windows.indexOf(Windows.active) >= 0,
                    "icon": answer && !answer.failed ? (Tokens.dusk ? answer.Dusk : answer.Kiri) : "",
                    "iconHow": answer?.how ?? ""
                };
            }));
        }

        /// Returns the screens as JSON: { main, screens: [{ name, model, x, y }] }.
        function screens(): string {
            return JSON.stringify({
                "main": Screens.main?.name ?? "",
                "screens": Screens.list.map(s => ({
                            "name": s.name,
                            "model": s.model,
                            "x": s.x,
                            "y": s.y
                        }))
            });
        }

        /// Pins the app with desktop entry ID `app`, as "Pin to dock" in its dock menu does.
        function pin(app: string): void {
            Apps.pin(app);
        }

        /// Unpins the app with desktop entry ID `app`, as "Unpin from dock" does.
        function unpin(app: string): void {
            Apps.unpin(app);
        }

        /// Does what a left click on the dock item `key` does.
        function click(key: string): void {
            Apps.clickDockItem(key);
        }

        /// Starts the app with desktop entry ID `app`, as the dock does.
        function launch(app: string): void {
            Apps.launch(app);
        }

        /// Runs `command` (words split on spaces) as Apps.launchCommand does, named "test".
        function launchCommand(command: string): void {
            Apps.launchCommand("test", "Test", command.split(" "));
        }

        /// Does what a click on the bar's show-desktop button does.
        function showDesktop(): void {
            Windows.toggleDesktop();
        }

        /// Asks the compositor to make the first window of app `appId` fullscreen, or not, the
        /// way a game asks for it.
        function setFullscreen(appId: string, on: bool): void {
            const t = Windows.toplevels.find(w => w.appId === appId);
            if (t)
                t.fullscreen = on;
        }

        /// Does what a click on the bar clock of screen `name` does: opens or closes the calendar.
        function clickClock(name: string): void {
            const screen = Screens.byName(name);
            if (screen)
                Popups.toggle("calendar", screen, screen.width / 2);
        }

        /// Opens or closes quick settings on output `name`, as a click on the bar's ⋮ button
        /// does (under the bar's right end).
        function clickQuickSettings(name: string): void {
            const screen = Screens.byName(name);
            if (screen)
                Popups.toggle("quicksettings", screen, screen.width);
        }

        /// Returns the Settings window's state as JSON: { shown, page, windows (how many
        /// toplevels have its app ID), sunVisible, motionReduced, idleDimAfter, metrics (the
        /// config as the shell applied it), readState (Config's) }.
        function settings(): string {
            return JSON.stringify({
                "shown": Settings.shown,
                "page": Settings.page,
                "windows": Windows.toplevels.filter(t => t.appId === Settings.appId && t.title === Settings.windowTitle).length,
                "sunVisible": Config.sunVisible,
                "motionReduced": Config.motionReduced,
                "idleDimAfter": Config.idleDimAfter,
                "metrics": Config.barMetrics,
                "readState": Config.readState
            });
        }

        /// Does what a Settings control does: sets config key `key` to `json` (a JSON value
        /// without commas or brackets: qs ipc splits arguments there). Returns "saved" or
        /// "refused".
        function settingsChange(key: string, json: string): string {
            return Settings.change(key, JSON.parse(json)) ? "saved" : "refused";
        }

        /// Does what the Bar page's toggles do: shows the metrics `names` (space-separated).
        /// Its own hook, as qs ipc takes a JSON list's brackets and commas apart.
        function settingsMetrics(names: string): string {
            return Settings.change("bar.metrics", names.split(" ").filter(n => n !== "")) ? "saved" : "refused";
        }

        /// Does what a Settings row's Reset does for config key `key`.
        function settingsReset(key: string): string {
            return Settings.reset(key) ? "saved" : "refused";
        }

        /// Returns the popups' state as JSON: { open, screen, menu (whether a context menu
        /// is open) }.
        function popups(): string {
            return JSON.stringify({
                "open": Popups.current,
                "screen": Popups.screen?.name ?? "",
                "menu": Menus.shown !== null
            });
        }

        /// Returns the launcher's state as JSON: { open, query, category, results (the apps'
        /// names, best first), highlighted, armed, recent (app IDs, latest first) }.
        function launcher(): string {
            return JSON.stringify({
                "open": Launcher.open,
                "query": Launcher.query,
                "category": Launcher.category,
                "results": Launcher.results.map(e => e.name),
                "highlighted": Launcher.highlighted,
                "armed": Session.armed,
                "recent": Array.from(ShellState.recentApps)
            });
        }

        /// Presses the launcher's Restart or Shut down ("restart" or "shutdown"), as its
        /// button does. In a test session neither can run, so this must leave nothing armed.
        function launcherPower(action: string): void {
            Session.press(action);
        }

        /// Returns the lock's state as JSON: { locked, secure, checking, problem, remembered
        /// (the state file's flag) }.
        function lock(): string {
            return JSON.stringify({
                "locked": Lock.locked,
                "secure": Lock.secure,
                "checking": Lock.checking,
                "problem": Lock.problem,
                "remembered": ShellState.locked
            });
        }

        /// Returns idle's state as JSON: { dimmed, heldBy }.
        function idle(): string {
            return JSON.stringify({
                "dimmed": Idle.dimmed,
                "heldBy": Idle.heldBy
            });
        }

        /// Returns the notifications' state as JSON: { history, toasts, held, doNotDisturb }.
        function notifications(): string {
            return JSON.stringify({
                "history": Notifications.history.length,
                "toasts": Notifications.toasts.length,
                "held": Notifications.held.length,
                "doNotDisturb": Notifications.doNotDisturb
            });
        }

        /// Turns the user's Do Not Disturb on or off, as quick settings will.
        function setDoNotDisturb(on: bool): void {
            Notifications.setDoNotDisturb(on);
        }

        /// Turns Dusk on or off, as the theme switch in quick settings does.
        function setDusk(on: bool): void {
            Appearance.setDusk(on);
        }

        /// Sets the app icon style, as the quick settings switch does: "kiri" or "apps".
        function setIconStyle(style: string): void {
            AppIcons.setStyle(style);
        }

        /// Returns the theme as JSON: { dusk, tokensDusk, panel, applied }.
        function appearance(): string {
            return JSON.stringify({
                "dusk": Appearance.dusk,
                "tokensDusk": Tokens.dusk,
                "panel": String(Tokens.panel),
                "applied": Appearance.applied
            });
        }

        /// Reloads the shell hard: every object, every service too, is made again from nothing
        /// and reads its files anew, in the same session.
        function reload(): void {
            Quickshell.reload(true);
        }

        /// Reloads the shell softly, as Quickshell does when the shell's files change: objects
        /// that can hand their state to their new selves (the session lock) do.
        function softReload(): void {
            Quickshell.reload(false);
        }

        /// Dismisses the newest notification, as a right click on its card does.
        function dismissNewest(): void {
            if (Notifications.history.length > 0)
                Notifications.dismiss(Notifications.history[0]);
        }

        /// Empties the history, as "Clear all" does.
        function clearNotifications(): void {
            Notifications.clearAll();
        }

        /// Clicks button `index` of the newest notification that has buttons.
        function clickNotificationButton(index: int): void {
            const entry = Notifications.history.find(e => Notifications.buttonsOf(e).length > index);
            if (entry)
                Notifications.press(entry, index);
        }

        /// Posts (or replaces) the shell's test card, with buttons "Do it" and "Later".
        function postTestCard(text: string): void {
            Notifications.postCard("test", "Test card", text, "app", [
                {
                    "id": "do",
                    "label": "Do it"
                },
                {
                    "id": "later",
                    "label": "Later"
                }
            ], id => root.cardPressed = id, "toast");
        }

        /// Returns the button pressed on the test card, or "".
        function testCardPressed(): string {
            return root.cardPressed;
        }

        /// Returns the sound output as JSON: { available, percent, muted, changes }, changes
        /// counting the volume or mute changes reported since the shell started.
        function audio(): string {
            return JSON.stringify({
                "available": Audio.available,
                "percent": Audio.percent,
                "muted": Audio.muted,
                "changes": root.audioChanges
            });
        }

        /// Returns the volume pill's state as JSON: { shown, leaving, screen }.
        function osd(): string {
            return JSON.stringify({
                "shown": Osd.shown,
                "leaving": Osd.leaving,
                "screen": Osd.screen?.name ?? ""
            });
        }

        /// Returns what quick settings would show, as JSON: { network: { available, title,
        /// subtitle, active }, bluetooth: { available, enabled, connected }, power: {
        /// available, profile, battery } }. Read only: nothing on the machine changes.
        function status(): string {
            return JSON.stringify({
                "network": Object.assign({
                    "available": NetworkStatus.available
                }, NetworkStatus.tile),
                "bluetooth": {
                    "available": BluetoothStatus.available,
                    "enabled": BluetoothStatus.enabled,
                    "connected": BluetoothStatus.connectedCount
                },
                "power": {
                    "available": Power.profilesAvailable,
                    "profile": Power.profileNames[Power.profileIndex] ?? "",
                    "battery": Power.batteryPercent
                }
            });
        }

        /// Returns the traffic figures as JSON: { available, watching, device, upText,
        /// downText }. Read only.
        function traffic(): string {
            return JSON.stringify({
                "available": Traffic.available,
                "watching": Traffic.watching,
                "device": Traffic.device,
                "upText": Traffic.upText,
                "downText": Traffic.downText
            });
        }

        /// Returns the system metrics as JSON: { metrics, watching, cpu, ram, gpu, disk }, each
        /// metric's text as the bar shows it, or "" while it's hidden. Read only.
        function stats(): string {
            return JSON.stringify({
                "metrics": SystemStats.metrics,
                "watching": SystemStats.watching,
                "cpu": SystemStats.cpuAvailable ? SystemStats.cpuText : "",
                "ram": SystemStats.ramAvailable ? SystemStats.ramText : "",
                "gpu": SystemStats.gpuAvailable ? SystemStats.gpuText : "",
                "disk": SystemStats.diskAvailable ? SystemStats.diskText : ""
            });
        }

        /// Returns the clipboard history as JSON: { available, problem, labels }, labels being
        /// each entry on one line (ClipboardModel.label), newest first. Test sessions hold only the tests' own strings.
        function clipboard(): string {
            return JSON.stringify({
                "available": Clipboard.available,
                "problem": Clipboard.problem,
                "labels": Clipboard.entries.map(e => ClipboardModel.label(e, "Image", "Data"))
            });
        }

        /// Reads the clipboard history again.
        function clipboardRefresh(): void {
            Clipboard.refresh();
        }

        /// Copies back the clipboard entry at `index` (0 is the newest), as a click does.
        function clipboardCopy(index: int): void {
            const e = Clipboard.entries[index];
            if (e)
                Clipboard.copy(e.id);
        }

        /// Removes the clipboard entry at `index`, as a right click does.
        function clipboardRemove(index: int): void {
            const e = Clipboard.entries[index];
            if (e)
                Clipboard.remove(e.id);
        }

        /// Empties the clipboard history, as "Clear all" does.
        function clipboardClear(): void {
            Clipboard.clear();
        }

        /// Returns the tray as JSON: { available, items: [tooltip], menu: { open, labels,
        /// marks } }, marks being each entry's "checkbox"/"radio" plus "*" if checked, "-" if
        /// disabled, ">" for a submenu and "<" for back. Test sessions hold only the fake app.
        function tray(): string {
            return JSON.stringify({
                "available": Tray.available,
                "items": Tray.items.map(i => Tray.tooltip(i)),
                // How each item's icon was made, as TrayGrid asks for it.
                "icons": Tray.items.map(i => AppIcons.answer(i.icon, i.id, i.title !== "" ? i.title : i.id, [])?.how ?? ""),
                "menu": {
                    "open": Tray.menuOpen,
                    "labels": Tray.menuEntries.map(e => e.separator ? "---" : e.text),
                    "marks": Tray.menuEntries.map(e => (e.check ?? "") + (e.checked ? "*" : "") + (e.disabled ? "-" : "") + (e.submenu ? ">" : "") + (e.back ? "<" : ""))
                }
            });
        }

        /// Does what a left click on tray item `index` does.
        function trayActivate(index: int): void {
            const item = Tray.items[index];
            if (item)
                Tray.activate(item);
        }

        /// Opens the menu of tray item `index`, as a right click does.
        function trayOpenMenu(index: int): void {
            const item = Tray.items[index];
            if (item)
                Tray.openMenu(item);
        }

        /// Opens the submenu at menu entry `index` of the open tray menu.
        function trayEnter(index: int): void {
            Tray.enter(index);
        }

        /// Goes back from a tray submenu.
        function trayBack(): void {
            Tray.back();
        }

        /// Chooses menu entry `index` of the open tray menu.
        function trayTrigger(index: int): void {
            Tray.trigger(index);
        }

        /// Returns the screen-share request as JSON: { pending, loaded, offered, keyScreen }.
        function share(): string {
            return JSON.stringify({
                "pending": ScreenShare.pending,
                "loaded": ScreenShare.loaded,
                "offered": ScreenShare.offered,
                "keyScreen": ScreenShare.keyScreen
            });
        }

        /// Checks for updates now (in test sessions, the fake checkupdates).
        function checkUpdates(): void {
            Updates.check();
        }

        /// Does what a click on the bar's updates icon does: shows the card again.
        function clickUpdates(): void {
            Updates.showCard();
        }

        /// Returns the update state as JSON: { available, count, problem, title, details }.
        function updates(): string {
            return JSON.stringify({
                "available": Updates.available,
                "count": Updates.count,
                "problem": Updates.problem,
                "title": Updates.title,
                "details": Updates.details
            });
        }

        /// Returns the brightness service's state as JSON: { available, percent, monitors }.
        /// Read only: nothing is written to the monitors.
        function brightness(): string {
            return JSON.stringify({
                "available": Brightness.available,
                "percent": Brightness.percent,
                "monitors": Brightness.displays.length
            });
        }

        /// Switches the night light on or off, as its tile and the dock button do.
        function setNightLight(on: bool): void {
            NightLight.setEnabled(on);
        }

        /// Returns the night light's state as JSON: { enabled, active, running, problem,
        /// subtitle }.
        function nightLight(): string {
            return JSON.stringify({
                "enabled": NightLight.enabled,
                "active": NightLight.active,
                "running": NightLight.running,
                "problem": NightLight.problem,
                "subtitle": NightLight.subtitle
            });
        }

        /// Returns the session footer's state as JSON: { user, realSession, canLogOut,
        /// canPowerOff }.
        function session(): string {
            return JSON.stringify({
                "user": Session.userName,
                "realSession": Session.realSession,
                "canLogOut": Session.canLogOut,
                "canPowerOff": Session.canPowerOff
            });
        }

        /// Logs out, as the Log out button's second click does. In the test session that
        /// ends the test session's own labwc.
        function logOut(): void {
            Session.logOut();
        }

        /// Returns the open windows as JSON: [{ appId, minimized, maximized, fullscreen, activated,
        /// screen }], screen being the name of the first output the window is on.
        function windows(): string {
            return JSON.stringify(Windows.toplevels.map(t => ({
                        "appId": t.appId,
                        "minimized": t.minimized,
                        "maximized": t.maximized,
                        "fullscreen": t.fullscreen,
                        "activated": t.activated,
                        "screen": t.screens[0]?.name ?? ""
                    })));
        }
    }
}
