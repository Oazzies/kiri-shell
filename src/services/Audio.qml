pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "AudioModel.js" as AudioModel
import qs.theme

// Audio: the sound output, through PipeWire (Linux's audio server; Quickshell talks to it
// directly). It follows the default output device (the "sink"), so headphones that take
// over are followed, and it is what the bar's volume icon, quick settings and the volume
// pill show. The volume keys don't come through here: labwc runs wpctl for them, so they
// work even when the shell is down, and this service sees the change like any other.
// With no output, or PipeWire restarting, `available` is false and the volume controls
// hide; it recovers when an output appears. The arithmetic is in AudioModel.js.
Singleton {
    id: root

    /// The default output device, or null. Quickshell drops it to null for a moment when
    /// the default changes.
    readonly property PwNode sink: Pipewire.defaultAudioSink
    /// True when there's an output whose volume can be read and set.
    readonly property bool available: root.sink !== null && root.sink.ready && root.sink.audio !== null
    /// The output volume: 0 is silent, 1 is 100 %. Above 1 only if something else
    /// over-amplified it.
    readonly property real volume: root.available ? root.sink.audio.volume : 0
    /// True while the output is muted.
    readonly property bool muted: root.available && root.sink.audio.muted
    /// The output volume in whole percent, as shown.
    readonly property int percent: AudioModel.percent(root.volume)
    /// The output device's name, such as "WF-1000XM5", or "".
    readonly property string deviceName: root.available ? (root.sink.description || root.sink.nickname || root.sink.name) : ""
    /// Internal: the last reading of the output, as AudioModel.isLevelChange takes it.
    property var lastReading: null

    /// Emitted when the volume or mute of the output changes, whoever changed it (the volume
    /// keys, the slider, another app), but not when another device becomes the output.
    signal levelChanged

    /// Sets the output volume (0 to 1, limited to that). Unmutes, as raising a muted
    /// volume is meant to be heard.
    function setVolume(volume: real): void {
        if (!root.available)
            return;
        root.sink.audio.volume = AudioModel.clamp(volume);
        if (root.sink.audio.muted && volume > 0)
            root.sink.audio.muted = false;
    }

    /// Changes the output volume by `steps` volume steps, up or down (a scroll on the bar).
    function step(steps: int): void {
        if (root.available)
            root.setVolume(AudioModel.stepped(root.volume, steps * Tokens.volumeStep));
    }

    /// Mutes or unmutes the output.
    function toggleMute(): void {
        if (root.available)
            root.sink.audio.muted = !root.sink.audio.muted;
    }

    onAvailableChanged: {
        if (root.available) {
            // From the sink itself: deviceName's binding may not have caught up yet.
            console.info(Log.audio, "output: " + (root.sink.description || root.sink.nickname || root.sink.name));
        } else if (Pipewire.ready) {
            // Also for a moment while another device takes over (the default sink "may
            // briefly become null", Quickshell docs), so not a warning.
            console.info(Log.audio, "no sound output for now; volume controls hidden");
        }
    }

    // No output after PipeWire's sync, at start or after PipeWire restarts: that's the
    // warning. Before the sync the output is only not known yet.
    Connections {
        function onReadyChanged() {
            if (Pipewire.ready && Pipewire.defaultAudioSink === null)
                console.warn(Log.audio, "no sound output; volume controls hidden until one appears");
        }

        target: Pipewire
    }

    // One reading per change: a new device is no level change, so headphones taking over
    // don't flash the volume pill.
    readonly property var reading: root.available ? {
        "id": root.sink.id,
        "volume": root.volume,
        "muted": root.muted
    } : null
    onReadingChanged: {
        const changed = AudioModel.isLevelChange(root.lastReading, root.reading);
        root.lastReading = root.reading;
        if (changed)
            root.levelChanged();
    }

    // Volume and mute are only valid on a node the shell has bound (Quickshell docs,
    // PwObjectTracker).
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }
}
