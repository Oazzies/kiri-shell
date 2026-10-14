# ADR 0005: KWallet as the keyring, not gnome-keyring

- Status: accepted (owner decision, 2026-12-06)
- Date: 2026-12-06

## Context

Apps store passwords through the Secret Service D-Bus API (`org.freedesktop.secrets`). The
original stack named gnome-keyring. On this machine, KWallet already provides that API:

- `ksecretd` owns `org.freedesktop.secrets`.
- `kwallet-pam` unlocks it at login.
- It holds the owner's existing secrets.
- Plasma's portal config routes the Secret portal to `kwallet`.

KDE Plasma stays installed as the fallback, and it must keep working. If gnome-keyring were
installed too, both programs could claim the same D-Bus name. Which one wins would then
depend on start order and activation files, and secrets could break in Plasma.

## Decision

Use **KWallet** (`ksecretd`) as the secret service in the Greige session too. Install no
gnome-keyring.

- The Greige portal config (Phase 1) routes `org.freedesktop.impl.portal.Secret` to
  `kwallet`.
- The Phase 1 session setup makes sure `ksecretd` is available in the Greige session through
  D-Bus activation, and that `kwallet-pam` unlocks it at login. Both get checked in the real
  session, with the owner's go.

## Consequences

- One set of secrets, shared by both sessions. Nothing changes for Plasma.
- No package to install, and no D-Bus name clash.
- KWallet's unlock and first-run dialogs are KDE-styled. They appear rarely, because PAM
  unlocks the wallet at login.
- This is a change to the stack in `CLAUDE.local.md`. The owner approved it in the Phase 0
  conversation.

## Alternatives rejected

- **gnome-keyring:** risks a D-Bus name clash with `ksecretd`, and would split secrets between
  the two sessions.
- **KeePassXC as the Secret Service:** adds an app and a manual unlock step, and would also
  clash with `ksecretd`.
