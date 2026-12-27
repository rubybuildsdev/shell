import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.services

PageBase {
    id: root

    // Temperature units (there must be one for each value of the TemperatureUnit enum)
    readonly property list<MenuItem> tempItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: TemperatureUnit.Auto
        },
        MenuItem {
            text: Tr.tr("°C")
            value: TemperatureUnit.Celsius
        },
        MenuItem {
            text: Tr.tr("°F")
            value: TemperatureUnit.Fahrenheit
        },
        MenuItem {
            text: Tr.tr("K")
            value: TemperatureUnit.Kelvin
        }
    ]

    // Data size units (there must be one for each value of the DataUnit enum)
    readonly property list<MenuItem> dataItems: [
        MenuItem {
            text: Tr.tr("Binary (KiB, MiB)")
            value: DataUnit.Binary
        },
        MenuItem {
            text: Tr.tr("Decimal (KB, MB)")
            value: DataUnit.Decimal
        }
    ]

    // Clock formats (there must be one for each value of the ClockFormat enum)
    readonly property list<MenuItem> clockItems: [
        MenuItem {
            text: Tr.tr("Auto")
            value: ClockFormat.Auto
        },
        MenuItem {
            text: Tr.tr("12-hour")
            value: ClockFormat.TwelveHour
        },
        MenuItem {
            text: Tr.tr("24-hour")
            value: ClockFormat.TwentyFourHour
        }
    ]

    property var cityResults: []
    property bool citySearching: false
    property string citySearchStatus: ""

    function searchCities(query: string): void {
        const trimmed = query.trim();
        if (trimmed.length < 2) {
            cityResults = [];
            citySearching = false;
            citySearchStatus = "";
            return;
        }
        citySearching = true;
        citySearchStatus = "";
        const lang = Tr.locale.name.split("_")[0] || "en";
        const url = `https://nominatim.openstreetmap.org/search?q=${encodeURIComponent(trimmed)}&format=jsonv2&addressdetails=1&limit=10&accept-language=${lang}`;
        Requests.get(url, text => {
            citySearching = false;
            try {
                const json = JSON.parse(text);
                cityResults = json;
                if (cityResults.length === 0)
                    citySearchStatus = Tr.tr("No cities found");
            } catch (error) {
                cityResults = [];
                citySearchStatus = Tr.tr("Search failed, check your connection");
            }
        }, () => {
            citySearching = false;
            cityResults = [];
            citySearchStatus = Tr.tr("Search failed, check your connection");
        }, {
            "User-Agent": "caelestia-shell (https://github.com/rubybuildsdev/shell)"
        });
    }

    property Timer searchTimer: Timer {
        property string pendingQuery: ""

        interval: 800
        onTriggered: root.searchCities(pendingQuery)
    }

    title: Tr.tr("Language & region")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Language
        SectionHeader {
            first: true
            text: Tr.tr("Language")
        }

        SelectRow {
            first: true
            last: true
            label: Tr.tr("UI language")
            subtext: Tr.tr("The language used in the shell UI")
            active: menuItems.find(i => i.modelData === Tr.language) ?? autoLang
            onSelected: item => {
                Tr.language = item.modelData ?? ""; // qmllint disable missing-property
            }

            menuItems: [autoLang, ...langItems.instances]

            MenuItem {
                id: autoLang

                text: Tr.tr("Auto")
            }

            Variants {
                id: langItems

                model: Tr.supportedLanguages

                MenuItem {
                    required property string modelData

                    text: {
                        const locale = Qt.locale(modelData);
                        return locale.name === "C" ? modelData : locale.nativeLanguageName || locale.name;
                    }
                }
            }
        }

        // Weather
        SectionHeader {
            text: Tr.tr("Weather")
        }

        InfoRow {
            first: true
            icon: "location_on"
            label: Tr.tr("Current location")
            subtext: GlobalConfig.services.weatherLocation ? Tr.tr("Set manually") : Tr.tr("Detected automatically")
            value: Weather.city || Tr.tr("Loading...")
        }

        TextFieldRow {
            id: citySearchField

            label: Tr.tr("Search city")
            subtext: Tr.tr("Type a city name, then pick a result")
            placeholderText: Tr.tr("City name")
            onValueEdited: value => {
                searchTimer.pendingQuery = value;
                searchTimer.restart();
            }
            onEditingFinished: value => root.searchCities(value)
        }

        InfoRow {
            visible: root.citySearching || root.citySearchStatus
            icon: root.citySearching ? "progress_activity" : "search_off"
            label: root.citySearching ? Tr.tr("Searching...") : root.citySearchStatus
        }

        Repeater {
            model: root.cityResults

            RowButton {
                required property var modelData

                icon: "location_city"
                text: modelData.name
                subtext: modelData.display_name.split(", ").slice(1).join(", ")
                onClicked: {
                    GlobalConfig.services.weatherLocation = `${modelData.lat},${modelData.lon}`;
                    root.cityResults = [];
                    root.citySearchStatus = "";
                    citySearchField.clear();
                }
            }
        }

        RowButton {
            last: true
            icon: "my_location"
            text: Tr.tr("Use automatic location")
            subtext: Tr.tr("Detect from your internet connection")
            trailingIcon: GlobalConfig.services.weatherLocation ? "" : "check"
            disabled: !GlobalConfig.services.weatherLocation
            onClicked: {
                Weather.loc = "";
                Weather.city = "";
                GlobalConfig.services.weatherLocation = "";
            }
        }

        // Units
        SectionHeader {
            text: Tr.tr("Units")
        }

        SelectRow {
            first: true
            label: Tr.tr("Temperature")
            subtext: Tr.tr("Units for weather temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.weatherUnits)
            onSelected: item => GlobalConfig.services.weatherUnits = item.value
        }

        SelectRow {
            label: Tr.tr("System temperatures")
            subtext: Tr.tr("Units for CPU and GPU temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.sensorUnits)
            onSelected: item => GlobalConfig.services.sensorUnits = item.value
        }

        SelectRow {
            last: true
            label: Tr.tr("Data sizes")
            subtext: Tr.tr("Units for data sizes and network speeds")
            menuItems: root.dataItems
            active: root.dataItems.find(i => i.value === GlobalConfig.services.dataUnits)
            onSelected: item => GlobalConfig.services.dataUnits = item.value
        }

        // Time & date
        SectionHeader {
            text: Tr.tr("Time & date")
        }

        SelectRow {
            first: true
            last: true
            label: Tr.tr("Clock format")
            subtext: Tr.tr("How times are shown across the shell")
            menuOnTop: true
            menuItems: root.clockItems
            active: root.clockItems.find(i => i.value === GlobalConfig.services.clockFormat)
            onSelected: item => GlobalConfig.services.clockFormat = item.value
        }
    }
}
