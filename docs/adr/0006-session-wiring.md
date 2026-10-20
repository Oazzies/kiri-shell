# ADR 0006: how the Greige session starts its parts

- Status: accepted (Phase 1 plan, approved 2026-12-06)
- Date: 2026-12-06
- Amended: 2026-12-06 (Phase 2): apps start in their own systemd units. See "Amendment" below.

## Context

ADR 0003 has uwsm start labwc as a systemd user session. Once labwc runs, five more parts
need starting:

- the shell;
- the polkit agent;
- the KWallet unlock helper;
- the portals;
- the environment that keybinds need.

None of them may ever start inside the owner's Plasma session.

The constraint that shapes everything: **Plasma and Greige share one systemd user manager**
(one per user, not one per session). Plasma also reaches `graphical-session.target`. A unit
installed with `WantedBy=graphical-session.target` would therefore start the next time Plasma
logs in, and the shell would draw a second bar over Plasma's.

Checked on this machine (uwsm 0.27.3, labwc 0.20.3, Plasma 6):

- uwsm's `wayland-session@.target` binds to `graphical-session.target` and pulls in
  `wayland-session-xdg-autostart@.target`. That runs `/etc/xdg/autostart` entries through
  systemd's generator, which honours `OnlyShowIn` and skips `X-systemd-skip=true`.
- **Polkit:** the agent's autostart entry is `OnlyShowIn=KDE`, so it won't start under labwc.
  Its unit, `plasma-polkit-agent.service`, has no `[Install]` section.
- **KWallet:** `pam_kwallet_init.desktop` has `X-systemd-skip=true`, so the generator skips
  it. Its unit, `plasma-kwallet-pam.service`, has no `[Install]` section either.
- **Entries that will start under labwc:** `kdeconnectd`, `arch-update-tray`, the two limine
  notifiers and `xdg-user-dirs`. They have no `OnlyShowIn`, and they're harmless. The tray
  icons appear once the bar has a tray (Phase 4).
- **Portals:** xdg-desktop-portal reads `labwc-portals.conf` only when `XDG_CURRENT_DESKTOP`
  contains `labwc`. xdg-desktop-portal-wlr reads `xdg-desktop-portal-wlr/labwc` the same way.
  Both were confirmed with `xdg-desktop-portal -v` on an isolated bus.
- **Notifications:** Plasma's `org.kde.plasma.Notifications` activation file only runs
  `plasma_waitforname`. It can't start a competing notification server.

## Decision

- **`greige-session.target`** groups Greige's parts. Nothing enables it. labwc's `autostart`
  file, which is installed only into the real labwc config, starts it with
  `systemctl --user --no-block start greige-session.target`, and labwc's `shutdown` file
  stops it. labwc runs these files only in a labwc session, so Plasma never starts the
  target.
- The target has `BindsTo=graphical-session.target` and `After=graphical-session.target`, so
  it stops when uwsm ends the session. It `Wants=`:
  - `greige-shell.service`;
  - `plasma-polkit-agent.service`;
  - `plasma-kwallet-pam.service`.

  Plasma's units are reused as installed and never edited.
- **`greige-shell.service`** runs `qs -p ~/.local/share/greige/shell`:
  - `Restart=on-failure`, logging to the journal;
  - `PartOf=` both targets;
  - `Requisite=graphical-session.target`;
  - an `ExecCondition` that refuses to start unless `XDG_CURRENT_DESKTOP` contains `labwc`.
    This is a second guard if the unit is ever started by hand inside Plasma.
- **Portals** are routed by `labwc-portals.conf`:
  - GTK by default;
  - `wlr` for ScreenCast and Screenshot;
  - `kwallet` for Secret;
  - Inhibit disabled.

  Screen sharing picks its output through a zenity list until Greige has its own picker
  (backlog B-010).
- **`~/.config/labwc/environment`** sets `QS_CONFIG_PATH` to the installed shell. labwc gives
  it to keybind commands, so `qs ipc call launcher toggle` finds the right instance, and
  uwsm's labwc plugin exports it to the user manager.
- The nested dev session uses none of this. It runs labwc with the repo's generated config,
  which has no autostart, and starts `qs` directly on a private D-Bus bus (ADR 0003).

## Consequences

- **Plasma never starts a Greige unit.** Nothing is enabled, and the only thing that starts
  the target is a labwc session.
- **Never start `greige-session.target` by hand outside a Greige session.** `BindsTo=` pulls
  `graphical-session.target` in, so starting it from a TTY or from Plasma would activate a
  graphical session with no compositor, and confuse the next real one. `Requisite=` would
  avoid the pull, but it fails if `graphical-session.target` isn't yet active. labwc's
  autostart can run before uwsm declares the session reached, and that timing can only be
  checked in a real session. Revisit after the real-session test.
- **Greige and Plasma must not run at the same time.** Because they share a user manager,
  starting Greige from a TTY while Plasma is logged in would stop or confuse
  `graphical-session.target` for both. `docs/recovery.md` says to log out of Plasma first.
- **A TTY login doesn't unlock KWallet by itself.** `pam_kwallet5` is only in the Plasma
  Login Manager's PAM stack, so the first app that needs a secret asks for the wallet
  password once.
- **Apps aren't sorted into scopes.** Apps started by labwc keybinds (and later by the
  launcher) run inside labwc's own unit, not in their own `app-*.scope`. So a crashing app
  is logged under labwc's unit, and its memory counts toward labwc's. A later phase can run
  them through `uwsm app` (backlog B-011).
- The uwsm and labwc integration is still untested in a real session on this machine. It's
  tested once, with the owner's go, by following `docs/recovery.md`.

## Alternatives rejected

- **`WantedBy=graphical-session.target`:** starts in Plasma too, for the reason above.
- **`WantedBy=wayland-session@<instance>.target`** (uwsm's per-compositor target): it would
  avoid the autostart file, but it needs a `systemctl --user enable` link, and the instance
  name depends on how uwsm was invoked. That isn't verified on this machine. It can be
  revisited after the real-session test.
- **Starting everything from labwc's `autostart` directly:** no supervision, no restart on
  crash, no per-unit journal. This is what ADR 0003 rejected.
- **Copying Plasma's polkit and KWallet units under Greige names:** duplicates files that
  Plasma's packages keep up to date. `Wants=` on the originals needs no copy.

## Amendment (Phase 2): apps in their own units

The consequence "Apps aren't sorted into scopes" no longer holds. Since the dock launches
apps, a shell restart would otherwise take down every app it started, because they would
share the shell service's unit.

- The installed `~/.config/labwc/environment` sets `GREIGE_APP_LAUNCHER=uwsm`. The shell
  (`src/services/Apps.qml`) then starts apps with `uwsm app -t service -a <app> -- <id>.desktop`
  (or an action's command), and logs a non-zero exit with uwsm's error output.
- The installed `rc.xml` puts `uwsm app -t service -- ` before keybind commands (Super+E,
  and Super+Return, which `rc.xml.in` restates from labwc's defaults for this),
  through `scripts/gen-labwc --uwsm`.
- **A transient service, not uwsm's default scope.** With a scope, the `uwsm` process becomes
  the app, so it would stay a child of the shell for the app's whole life. A service is
  started by systemd itself, and `uwsm app` returns as soon as the unit has started, which
  also gives the shell an exit code to report.
- The nested dev session has no uwsm, so there apps start detached through Quickshell's own
  `DesktopEntry.execute()`, and keybinds run the command directly.
- This path is untested in a real session; backlog B-011 holds the checks.

