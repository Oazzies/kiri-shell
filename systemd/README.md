# systemd user units

- `greige-session.target`: everything the Greige desktop needs. labwc's autostart starts it
  in the Greige session only. ADR 0006 explains why it doesn't hang off
  `graphical-session.target`.
- `greige-shell.service`: the shell, restarted on failure, logging to the journal
  (`journalctl --user -u greige-shell`).

`scripts/install` copies these to `~/.config/systemd/user/`. Nothing here is enabled; the
session target is started by `labwc/session/autostart`.
