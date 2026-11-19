pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland._IdleNotify

// Idle: what happens when nobody touches the keyboard or mouse. After the config's
// idle.dimAfter seconds the screens dim (idle/IdleDim.qml), after idle.lockAfter the screen
// locks, and after idle.suspendAfter the computer locks and sleeps; 0 turns a step off.
// labwc does the timing (the ext-idle-notify protocol): the shell is told when a timeout
// passes and when input comes back, and runs no timer of its own. Idle is held off while a
// media player plays (MPRIS), while a window is fullscreen (a game, a video), and while an
// app asks labwc not to idle (the idle-inhibit protocol, which video players and games use).
Singleton {
    id: root

    /// Whether the screens are dimmed for idle.
    readonly property bool dimmed: (dimStep.object as IdleMonitor)?.isIdle ?? false
    /// Whether idle is held off, and why: "media", "fullscreen" or "".
    readonly property string heldBy: root.playing ? "media" : Windows.anyFullscreen ? "fullscreen" : ""

    /// Internal: whether a media player is playing.
    // qmllint disable missing-property
    // The linter of Qt 6.12 doesn't resolve the player list's type, Quickshell's
    // UntypedObjectModel, from the Mpris module, so it can't see `values`, which is there at
    // run time.
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    // qmllint enable missing-property

    onHeldByChanged: console.info(Log.idle, root.heldBy === "" ? "idle no longer held off" : "idle held off: " + root.heldBy)

    // Each step's monitor is made again whenever its timeout changes (an Instantiator over a
    // one-item model): Quickshell 0.3.2's IdleMonitor ignores a new timeout once it's
    // running, but a new monitor starts with it (see docs/backlog.md, B-030). A step whose
    // timeout is 0 has no monitor.

    Instantiator {
        id: dimStep

        model: Config.idleDimAfter > 0 ? [Config.idleDimAfter] : []

        delegate: IdleMonitor {
            id: dimMonitor

            required property int modelData

            enabled: root.heldBy === ""
            timeout: dimMonitor.modelData
            respectInhibitors: true
            onIsIdleChanged: console.info(Log.idle, dimMonitor.isIdle ? "idle: dimming" : "input again: brightening")
        }
    }

    Instantiator {
        model: Config.idleLockAfter > 0 ? [Config.idleLockAfter] : []

        delegate: IdleMonitor {
            id: lockMonitor

            required property int modelData

            enabled: root.heldBy === ""
            timeout: lockMonitor.modelData
            respectInhibitors: true
            onIsIdleChanged: {
                if (!lockMonitor.isIdle)
                    return;
                console.info(Log.idle, "idle: locking");
                Lock.lock();
            }
        }
    }

    Instantiator {
        model: Config.idleSuspendAfter > 0 ? [Config.idleSuspendAfter] : []

        delegate: IdleMonitor {
            id: suspendMonitor

            required property int modelData

            enabled: root.heldBy === ""
            timeout: suspendMonitor.modelData
            respectInhibitors: true
            onIsIdleChanged: {
                if (!suspendMonitor.isIdle)
                    return;
                console.info(Log.idle, "idle: suspending");
                Lock.sleep();
            }
        }
    }
}
