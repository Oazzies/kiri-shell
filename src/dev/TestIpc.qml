import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// TestIpc: lets scripts/test-ui drive the shell without a pointer, which headless tests
// don't have. It calls the same service functions the dock and bar call on a click, and
// reports state as JSON. shell.qml creates it only when GREIGE_DEV_TEST=1; a normal session
// never has it. Use: `qs ipc call test <function> [args]`.
IpcHandler {
    target: "test"

    /// Returns the dock items as JSON: [{ key, pinned, windows, focused }].
    function dock(): string {
        return JSON.stringify(Apps.dockItems.map(item => ({
                    "key": item.key,
                    "pinned": item.pinned,
                    "windows": item.windows.length,
                    "focused": item.windows.indexOf(Windows.active) >= 0
                })));
    }

    /// Does what a left click on the dock item `key` does.
    function click(key: string): void {
        Apps.clickDockItem(key);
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

    /// Returns whether the desktop on the screen named `name` sees a fullscreen window there,
    /// which stops its clock from rolling.
    function hasFullscreen(name: string): bool {
        return Windows.hasFullscreen(Quickshell.screens.find(s => s.name === name) ?? null);
    }

    /// Returns the open windows as JSON: [{ appId, minimized, maximized, fullscreen, activated }].
    function windows(): string {
        return JSON.stringify(Windows.toplevels.map(t => ({
                    "appId": t.appId,
                    "minimized": t.minimized,
                    "maximized": t.maximized,
                    "fullscreen": t.fullscreen,
                    "activated": t.activated
                })));
    }
}
