pragma ComponentBehavior: Bound

import QtQuick
import "../services/SettingsModel.js" as Model
import qs.components
import qs.services
import qs.theme

// DisplaysPage: the Settings page for the screens: brightness (as in quick settings), which
// screen holds the bar and dock (screens.main), arranging the screens (wdisplays, as the
// desktop's menu does) and the night light's switch, hours and warmth (nightLight.*).
SettingsPage {
    id: root

    /// The main screen choices: "" for the leftmost, then each connected screen by name, and
    /// the configured one if it isn't connected.
    readonly property list<string> screenNames: {
        const names = [""].concat(Screens.list.map(s => s.name));
        const configured = Config.screensMain;
        if (configured !== "" && !Screens.list.some(s => s.name === configured || s.model === configured))
            names.push(configured);
        return names;
    }
    /// The night light's start choices, without its end time (they may not be the same).
    readonly property list<string> fromTimes: Model.withCurrent(Model.hours(), Config.nightLightFrom).filter(t => t !== Config.nightLightTo)
    /// Its end choices, without its start time.
    readonly property list<string> toTimes: Model.withCurrent(Model.hours(), Config.nightLightTo).filter(t => t !== Config.nightLightFrom)
    /// The night light's warmth choices, in kelvin.
    readonly property list<int> temperatures: Model.withCurrent(Model.TEMPERATURE_CHOICES, Config.nightLightTemperature)

    /// Returns how a main screen choice reads: "Leftmost screen", "DP-3 · DELL U2723QE".
    function screenLabel(name: string): string {
        if (name === "")
            return qsTr("Leftmost screen");
        const screen = Screens.byName(name);
        if (!screen)
            return qsTr("%1 (not connected)").arg(name);
        return screen.model !== "" ? name + " · " + screen.model : name;
    }

    /// Returns the index of the configured main screen in screenNames (a model matches too).
    function screenIndex(): int {
        const configured = Config.screensMain;
        const byModel = Screens.list.find(s => s.model === configured && s.name !== configured);
        const at = root.screenNames.indexOf(byModel ? byModel.name : configured);
        return Math.max(0, at);
    }

    title: qsTr("Displays")

    SettingRow {
        visible: Brightness.available
        title: qsTr("Brightness")

        Slider {
            width: Tokens.settingsControlWidth
            label: qsTr("Brightness")
            value: Brightness.level
            onMoved: value => Brightness.setLevel(value)
        }
    }

    SettingRow {
        title: qsTr("Main screen")
        description: qsTr("Where the bar and the dock are.")
        resettable: Config.screensMain !== ""
        onReset: Settings.reset("screens.main")

        Choice {
            label: qsTr("Main screen")
            options: root.screenNames.map(name => root.screenLabel(name))
            currentIndex: root.screenIndex()
            onActivated: index => {
                if (index === 0)
                    Settings.reset("screens.main");
                else
                    Settings.change("screens.main", root.screenNames[index]);
            }
        }
    }

    SettingRow {
        visible: DisplayLayout.enabled
        title: qsTr("Arrange displays")
        description: qsTr("Resolution, scale and where each screen is, in wdisplays.")

        Button {
            text: qsTr("Arrange")
            onClicked: DisplayLayout.arrange()
        }
    }

    SettingsHeading {
        text: qsTr("Night light")
    }

    SettingRow {
        title: qsTr("Night light")
        description: NightLight.problem !== "" ? NightLight.problem : NightLight.subtitle

        Toggle {
            label: qsTr("Night light")
            checked: NightLight.enabled
            onToggled: checked => NightLight.setEnabled(checked)
        }
    }

    SettingRow {
        title: qsTr("From")
        // Not when the default is To's time: the two may not be the same.
        resettable: Config.nightLightFrom !== Settings.fallback("nightLight.from") && Settings.fallback("nightLight.from") !== Config.nightLightTo
        onReset: Settings.reset("nightLight.from")

        Choice {
            label: qsTr("Night light from")
            options: root.fromTimes
            currentIndex: root.fromTimes.indexOf(Config.nightLightFrom)
            onActivated: index => Settings.change("nightLight.from", root.fromTimes[index])
        }
    }

    SettingRow {
        title: qsTr("To")
        resettable: Config.nightLightTo !== Settings.fallback("nightLight.to") && Settings.fallback("nightLight.to") !== Config.nightLightFrom
        onReset: Settings.reset("nightLight.to")

        Choice {
            label: qsTr("Night light to")
            options: root.toTimes
            currentIndex: root.toTimes.indexOf(Config.nightLightTo)
            onActivated: index => Settings.change("nightLight.to", root.toTimes[index])
        }
    }

    SettingRow {
        title: qsTr("Warmth")
        description: qsTr("Lower is warmer.")
        resettable: Config.nightLightTemperature !== Settings.fallback("nightLight.temperature")
        onReset: Settings.reset("nightLight.temperature")

        Choice {
            label: qsTr("Night light warmth")
            options: root.temperatures.map(k => k + " K")
            currentIndex: root.temperatures.indexOf(Config.nightLightTemperature)
            onActivated: index => Settings.change("nightLight.temperature", root.temperatures[index])
        }
    }
}
