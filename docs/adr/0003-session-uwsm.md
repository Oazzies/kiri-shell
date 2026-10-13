# ADR 0003: uwsm for session management

- Status: accepted
- Date: 2026-12-06

## Context

A desktop session has to start the compositor, then the shell, portals, polkit agent and
secret service, in order. It has to restart the shell if it crashes, send logs to the
journal, and shut down cleanly. A compositor's own autostart file can launch programs, but it
doesn't supervise them. systemd user units do: they restart on failure, order startup,
capture logs and track the graphical session.

uwsm (Universal Wayland Session Manager) runs a Wayland compositor as a proper systemd user
session. It provides the `graphical-session.target` that user units hang off.

## Decision

Use **uwsm** (0.27.3 at the time of writing) to start labwc in the real session.

- The shell runs as a **systemd user service** with `Restart=on-failure`, bound to the
  graphical session.
- uwsm's built-in labwc plugin
  (`/usr/share/uwsm/plugins/labwc.sh`) makes three adjustments:
  - adds `wlroots` to `XDG_CURRENT_DESKTOP`;
  - turns a reload into SIGHUP, so labwc reloads its config;
  - exports labwc's environment.
- **uwsm is not used in the nested dev loop.** There it would start units in the systemd user
  manager of the owner's running KDE session. The nested loop runs `labwc` and `qs` directly
  on a private D-Bus bus instead.

## Consequences

- Shell crashes are restarted by systemd, and logs land in the journal (`journalctl --user`).
- Exits must go through `uwsm stop`, not labwc's own Exit and not by killing labwc. The power
  actions in the shell (Phase 5) must respect that.
- A login entry for the uwsm-managed session is added only when the owner asks. The package's
  plain `labwc.desktop` is kept out (discovery.md §5).
- The uwsm and labwc integration is confirmed from source but untested on this machine. It is
  tested first in a real session, with the owner's go, in Phase 1.

## Alternatives rejected

- **labwc's `autostart` file only:** no supervision, no restart on crash, no journal
  separation per service.
- **A hand-written systemd setup (custom targets, `systemctl --user import-environment` in
  autostart):** this is what uwsm already does, tested by others. Keeping our own copy adds
  maintenance.
- **Running the shell from the display manager session's Exec line:** no supervision, and the
  shell's lifetime gets tied to a shell script.
