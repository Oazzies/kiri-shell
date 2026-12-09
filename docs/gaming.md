# Games on Kiri

How games run in a Kiri session, the one known problem, and the launch options that avoid
it. `scripts/test-games` checks all of this in a headless session set up like the owner's
screens (see `testing.md`).

## How a game runs

Most Steam games are Windows games run by **Proton** (Valve's build of Wine). Proton draws
them as **X11** windows: X11 is the older Linux window system, and **Xwayland** is an X11
server inside the Wayland session that labwc starts the first time an X11 app opens.
labwc then manages those windows through its X11 window manager (part of wlroots).

When a window is fullscreen, Kiri steps aside:

- the bar and dock go under the game (labwc draws fullscreen windows above them);
- notifications are held and shown when the game ends;
- idle is held off, so the screen doesn't dim or lock;
- the system metrics in the bar stop reading;
- labwc turns on adaptive sync (VRR) and lets the game tear for lower input lag
  (`labwc/rc.xml.in`, `allowTearing` and `adaptiveSync`).

All of this depends on labwc seeing the window as **fullscreen**. A game that only covers
the screen, without the fullscreen state, gets none of it.

## Known problem: a game that opens two windows (B-056)

Some games open a small window first (a splash or loading window), then their game window,
then close the first. With Wine 10 or later (Proton 10 and 11 included) on labwc 0.20.3, the
game window's request for fullscreen can be lost on the way between Wine and labwc's X11
window manager. Wine reports `mismatch _NET_WM_STATE 0, expected 0x2` (fullscreen) in its
log. The game then sits under the bar and dock as an ordinary window, without adaptive
sync.

Overwatch showed this on 2026-12-08, and also never became the active window: it took
typing in its text boxes but not Escape or WASD. The test game in the same state still gets
its keys, so that half isn't reproduced yet. A likely cause, from Wine 11's source
(`dlls/winex11.drv/event.c`): Wine ignores the window manager's focus offer
(`WM_TAKE_FOCUS`) for a window while another of its windows is in the foreground, unless the
offer's time is later than that window's; wlroots sends the offer with time 0 ("now"), so
it never is. KDE's window manager sends real times, which fits Overwatch working on Plasma.
gamescope avoids both halves.

It isn't Kiri's doing: Kiri's own surfaces never take the keyboard from a game (tested),
and the window state is between Wine and labwc. `scripts/test-games` reproduces it with its
`splash` game every time, and reports it as KNOWN until it's fixed upstream.

### The workaround: gamescope

**gamescope** is Valve's small compositor for games (the one the Steam Deck uses). It runs
the game inside its own X server and shows labwc one ordinary Wayland window that asks for
fullscreen, which labwc always honours. The game sees a single screen of the size given.

In Steam: the game's **Properties → General → Launch options**. Put `gamescope … --` just
before `%command%`, after any other settings. For the owner's 4K Dell (3840×2160, 60 Hz),
with the shader-cache settings kept:

```
LD_PRELOAD="" __GL_SHADER_DISK_CACHE_SIZE=10000000000 __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1 gamemoderun gamescope -W 3840 -H 2160 -r 60 -f --force-grab-cursor -- %command%
```

For the 1440p Gigabyte (2560×1440, 165 Hz): `gamescope -W 2560 -H 1440 -r 165 -f --force-grab-cursor --`.

- `-W`/`-H`: the size gamescope shows the game at, in the screen's own pixels; `-r`: the
  frame rate cap.
- `-f`: fullscreen.
- `--force-grab-cursor`: keeps the mouse inside the game, which games that aim with it need.
- In the game's own settings, choose **Fullscreen** at the same size.

gamescope opens on the screen with the pointer: put the pointer on the screen to play on
before starting the game. To go back, take out the `gamescope … --` part.

`scripts/test-games` checks gamescope with the same splash game that shows the problem:
gamescope is fullscreen on the main screen, covers the bar and dock, and the game in it is
the foreground window with the keyboard and raw input. That's the headless test session;
with Overwatch itself, on the real screens, it's still to be confirmed by the owner.

### Not recommended: Proton's Wayland driver

`PROTON_ENABLE_WAYLAND=1` makes Proton draw the game as a Wayland window instead (Wine's
Wayland driver, still experimental). It asks for fullscreen properly, but on a screen
shown at 150 % it sizes the game in the screen's own pixels: on the owner's Dell, Overwatch
covered one and a half screens, its display list showed "Unknown", and Steam Input doesn't
work with it.

## Reporting B-056 upstream

What a report needs, from `scripts/test-games`' logs (`.dev/test-games/wine-splash.log`
with `WINEDEBUG=warn+x11drv`): Wine sets `_NET_WM_STATE_FULLSCREEN` on the second window
before mapping it, while its first window is still mapped and focused; labwc 0.20.3 and
wlroots 0.20.2 then map the window as an ordinary one, and Wine reads `_NET_WM_STATE` as
empty for that request. On a slower run (Wine's tracing on) the request survives, so it's a
race. The test game (`tests/games/wingame.c`, mode `splash`) reproduces it. Where to report
(labwc, wlroots or Wine) needs the X11 event order, from an `xtrace` of the run.
