/*
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Controls as QtControls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "place.js" as Place

KCM.SimpleKCM {
    property alias cfg_showIss: showIss.checked
    property alias cfg_showStarship: showStarship.checked
    property alias cfg_showFalcon: showFalcon.checked
    property alias cfg_showHeavy: showHeavy.checked
    property alias cfg_showGlenn: showGlenn.checked
    property alias cfg_showSls: showSls.checked
    property alias cfg_showElectron: showElectron.checked
    property alias cfg_skipStarlink: skipStarlink.checked
    property alias cfg_showPad: showPad.checked
    property alias cfg_placeFromWeather: placeFromWeather.checked
    property alias cfg_place: place.text
    property alias cfg_onlyVisible: onlyVisible.checked
    property alias cfg_minElevation: minElevation.value
    property alias cfg_size: size.value
    property alias cfg_starshipSize: starshipSize.value
    property alias cfg_makeRoom: makeRoom.checked
    property alias cfg_inFront: inFront.checked
    property alias cfg_hideIcon: hideIcon.checked
    property alias cfg_showList: showList.checked

    // The system tray has its own settings for hiding icons and gives no room to its widgets
    readonly property bool inTray: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading) !== 0

    // The whole flight over the wallpaper, so far without SLS; the rest is in the list
    readonly property bool onDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
    // The other rockets and the ISS mean nothing on the desktop without the list
    readonly property bool listed: !onDesktop || showList.checked

    Kirigami.FormLayout {
        QtControls.Label {
            visible: onDesktop
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            wrapMode: Text.WordWrap
            text: i18nc("@info", "On the desktop the whole flight of a Falcon 9, Falcon Heavy, New Glenn, Electron or Starship plays over the wallpaper, about 12 minutes after the real launch, when the landing is known; an Electron without a landing plays sooner. Starship itself comes back about an hour later. It goes on under windows, and takes no power while they cover the desktop. The other rockets and the ISS are only in the list.")
        }
        QtControls.CheckBox {
            id: showList
            visible: onDesktop
            Kirigami.FormData.label: i18nc("@title:group", "On the desktop:")
            text: i18nc("@option:check", "Show the list of launches")
        }
        QtControls.Label {
            visible: onDesktop && !showList.checked
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            text: i18nc("@info", "To get back to these settings, right-click the desktop and enter the edit mode; the widget shows up there.")
        }
        QtControls.CheckBox {
            id: showIss
            visible: listed
            Kirigami.FormData.label: i18nc("@title:group", "Show:")
            text: i18nc("@option:check", "ISS when it flies over you")
        }
        QtControls.CheckBox {
            id: showStarship
            Kirigami.FormData.label: listed ? "" : showIss.Kirigami.FormData.label
            text: i18nc("@option:check", "Starship launches and landings")
        }
        QtControls.CheckBox {
            id: showFalcon
            text: i18nc("@option:check", "Falcon 9 launches and landings")
        }
        QtControls.CheckBox {
            id: skipStarlink
            enabled: showFalcon.checked
            leftPadding: Kirigami.Units.gridUnit * 1.5
            text: i18nc("@option:check", "Except Starlink, which flies several times a week")
        }
        QtControls.CheckBox {
            id: showHeavy
            text: i18nc("@option:check", "Falcon Heavy launches and landings")
        }
        QtControls.CheckBox {
            id: showGlenn
            text: i18nc("@option:check", "New Glenn launches and landings")
        }
        QtControls.CheckBox {
            id: showSls
            visible: listed
            text: i18nc("@option:check", "SLS launches")
        }
        QtControls.CheckBox {
            id: showElectron
            text: i18nc("@option:check", "Electron launches")
        }
        QtControls.CheckBox {
            id: showPad
            visible: !onDesktop
            text: i18nc("@option:check", "Rocket waiting on the pad, 15 minutes before the launch")
        }
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:listbox", "Preview:")
            QtControls.ComboBox {
                id: previewed
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                textRole: "text"
                model: onDesktop ? [
                    { name: "deskLand", text: i18nc("@item:inlistbox", "Falcon 9, landing on land") },
                    { name: "deskShip", text: i18nc("@item:inlistbox", "Falcon 9, landing at sea") },
                    { name: "deskShipLost", text: i18nc("@item:inlistbox", "Falcon 9, failed landing") },
                    { name: "deskShipNone", text: i18nc("@item:inlistbox", "Falcon 9 without a landing") },
                    { name: "deskHeavyLand", text: i18nc("@item:inlistbox", "Falcon Heavy, side boosters landing") },
                    { name: "deskHeavyLand+deskCoreShip", text: i18nc("@item:inlistbox", "Falcon Heavy, all three landing") },
                    { name: "deskHeavyLandLost", text: i18nc("@item:inlistbox", "Falcon Heavy, failed landing") },
                    { name: "deskHeavyShipNone", text: i18nc("@item:inlistbox", "Falcon Heavy without a landing") },
                    { name: "deskGlennShip", text: i18nc("@item:inlistbox", "New Glenn, landing at sea") },
                    { name: "deskGlennShipLost", text: i18nc("@item:inlistbox", "New Glenn, failed landing") },
                    { name: "deskElectronShipNone", text: i18nc("@item:inlistbox", "Electron without a landing") },
                    { name: "deskElectronShip", text: i18nc("@item:inlistbox", "Electron splashdown") },
                    { name: "deskElectronShipHeli", text: i18nc("@item:inlistbox", "Electron caught by a helicopter") },
                    { name: "deskElectronShipDrop", text: i18nc("@item:inlistbox", "Electron caught and dropped, 2022") },
                    { name: "deskSuperLand", text: i18nc("@item:inlistbox", "Starship, booster catch") },
                    { name: "deskSuperShip", text: i18nc("@item:inlistbox", "Starship, booster splashdown") },
                    { name: "deskSuperLandLost", text: i18nc("@item:inlistbox", "Starship, booster lost") },
                    { name: "deskStarLand", text: i18nc("@item:inlistbox", "Starship, ship catch") },
                    { name: "deskStarShip", text: i18nc("@item:inlistbox", "Starship, ship splashdown") },
                    { name: "deskStarShipLost", text: i18nc("@item:inlistbox", "Starship, ship lost") }
                ] : [
                    { name: "iss", text: i18nc("@item:inlistbox", "ISS") },
                    { name: "starshipLaunch", text: i18nc("@item:inlistbox", "Starship launch") },
                    { name: "boosterCatch", text: i18nc("@item:inlistbox", "Starship booster catch") },
                    { name: "shipCatch", text: i18nc("@item:inlistbox", "Starship ship catch") },
                    { name: "boosterSplash", text: i18nc("@item:inlistbox", "Starship booster splashdown") },
                    { name: "shipSplash", text: i18nc("@item:inlistbox", "Starship ship splashdown") },
                    { name: "boosterLoss", text: i18nc("@item:inlistbox", "Starship failed landing") },
                    { name: "starshipRud", text: i18nc("@item:inlistbox", "Starship RUD on the pad") },
                    { name: "starshipBreak", text: i18nc("@item:inlistbox", "Starship RUD in flight") },
                    { name: "starshipFail", text: i18nc("@item:inlistbox", "Starship RUD after the separation") },
                    { name: "falconLaunch", text: i18nc("@item:inlistbox", "Falcon 9 launch") },
                    { name: "falconDrone", text: i18nc("@item:inlistbox", "Falcon 9 landing at sea") },
                    { name: "falconLand", text: i18nc("@item:inlistbox", "Falcon 9 landing on land") },
                    { name: "falconLoss", text: i18nc("@item:inlistbox", "Falcon 9 failed landing") },
                    { name: "falconRud", text: i18nc("@item:inlistbox", "Falcon 9 RUD on the pad") },
                    { name: "falconBreak", text: i18nc("@item:inlistbox", "Falcon 9 RUD in flight") },
                    { name: "falconFail", text: i18nc("@item:inlistbox", "Falcon 9 RUD after the separation") },
                    { name: "heavyLaunch", text: i18nc("@item:inlistbox", "Falcon Heavy launch") },
                    { name: "heavySides", text: i18nc("@item:inlistbox", "Falcon Heavy side boosters landing") },
                    { name: "heavyRud", text: i18nc("@item:inlistbox", "Falcon Heavy RUD on the pad") },
                    { name: "heavyBreak", text: i18nc("@item:inlistbox", "Falcon Heavy RUD in flight") },
                    { name: "heavyFail", text: i18nc("@item:inlistbox", "Falcon Heavy RUD after the separation") },
                    { name: "glennLaunch", text: i18nc("@item:inlistbox", "New Glenn launch") },
                    { name: "glennDrone", text: i18nc("@item:inlistbox", "New Glenn landing at sea") },
                    { name: "glennLoss", text: i18nc("@item:inlistbox", "New Glenn failed landing") },
                    { name: "glennRud", text: i18nc("@item:inlistbox", "New Glenn RUD on the pad") },
                    { name: "glennBreak", text: i18nc("@item:inlistbox", "New Glenn RUD in flight") },
                    { name: "glennFail", text: i18nc("@item:inlistbox", "New Glenn RUD after the separation") },
                    { name: "slsLaunch", text: i18nc("@item:inlistbox", "SLS launch") },
                    { name: "slsRud", text: i18nc("@item:inlistbox", "SLS RUD on the pad, Orion escapes") },
                    { name: "slsBreak", text: i18nc("@item:inlistbox", "SLS RUD in flight, Orion escapes") },
                    { name: "slsFail", text: i18nc("@item:inlistbox", "SLS RUD after the separation") },
                    { name: "electronLaunch", text: i18nc("@item:inlistbox", "Electron launch") },
                    { name: "electronDrop", text: i18nc("@item:inlistbox", "Electron caught and dropped, 2022") },
                    { name: "electronHeli", text: i18nc("@item:inlistbox", "Electron caught by a helicopter") },
                    { name: "electronSplash", text: i18nc("@item:inlistbox", "Electron splashdown") },
                    { name: "electronRud", text: i18nc("@item:inlistbox", "Electron RUD on the pad") },
                    { name: "electronBreak", text: i18nc("@item:inlistbox", "Electron RUD in flight") },
                    { name: "electronFail", text: i18nc("@item:inlistbox", "Electron RUD after the separation") }
                ]
            }
            QtControls.Button {
                icon.name: "media-playback-start"
                text: i18nc("@action:button", "Play")
                onClicked: Plasmoid.configuration.preview = previewed.model[previewed.currentIndex].name + ":" + Date.now()
            }
        }

        QtControls.CheckBox {
            id: placeFromWeather
            visible: listed
            Kirigami.FormData.label: i18nc("@title:group", "Location:")
            text: i18nc("@option:check", "From the Weather Report widget")
        }
        QtControls.Label {
            visible: listed && placeFromWeather.checked
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            text: Plasmoid.configuration.weatherPlace !== ""
                ? i18nc("@info latitude and longitude", "Found: %1", Plasmoid.configuration.weatherPlace)
                : i18nc("@info", "Not found in this panel or its system tray. Enter the location yourself.")
        }
        QtControls.TextField {
            id: place
            visible: listed && !placeFromWeather.checked
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
            placeholderText: "51.4769N, 0.0005W"
        }
        QtControls.Label {
            visible: listed && !placeFromWeather.checked
            font: Kirigami.Theme.smallFont
            readonly property var found: Place.parse(place.text)
            readonly property string latitude: found ? Math.abs(found.latitude).toFixed(2) + "° " + (found.latitude < 0 ? "S" : "N") : ""
            readonly property string longitude: found ? Math.abs(found.longitude).toFixed(2) + "° " + (found.longitude < 0 ? "W" : "E") : ""
            color: found || place.text === "" ? Kirigami.Theme.textColor : Kirigami.Theme.negativeTextColor
            text: found ? i18nc("@info %1 latitude, %2 longitude", "Understood as %1, %2. It stays on this computer.", latitude, longitude)
                : place.text === "" ? i18nc("@info", "Paste latitude and longitude from a map. They stay on this computer.")
                : i18nc("@info", "This is not latitude and longitude, try 51.4769N, 0.0005W")
        }

        QtControls.CheckBox {
            id: onlyVisible
            visible: listed
            Kirigami.FormData.label: i18nc("@title:group", "ISS:")
            text: i18nc("@option:check", "Only passes you can really see in the sky")
        }
        RowLayout {
            visible: listed
            Kirigami.FormData.label: i18nc("@label:slider", "At least above the horizon:")
            QtControls.Slider {
                id: minElevation
                from: 5
                to: 60
                stepSize: 5
            }
            QtControls.Label {
                text: i18nc("@label degrees", "%1°", minElevation.value)
            }
        }
        RowLayout {
            visible: !onDesktop
            Kirigami.FormData.label: i18nc("@label:slider", "ISS size:")
            QtControls.Slider {
                id: size
                from: 50
                to: 200
                stepSize: 10
            }
            QtControls.Label {
                text: i18nc("@label percentage", "%1 %", size.value)
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:slider", "Rocket size:")
            QtControls.Slider {
                id: starshipSize
                from: 50
                to: 170
                stepSize: 10
            }
            QtControls.Label {
                text: i18nc("@label percentage", "%1 %", starshipSize.value)
            }
        }
        QtControls.CheckBox {
            id: makeRoom
            visible: !inTray && !onDesktop
            text: i18nc("@option:check", "Make room in the panel for the rocket")
        }
        QtControls.CheckBox {
            id: inFront
            visible: !onDesktop
            text: i18nc("@option:check", "In front of the icons")
        }
        QtControls.CheckBox {
            id: hideIcon
            visible: !inTray && !onDesktop
            text: i18nc("@option:check", "Hide the icon of this widget")
        }
        QtControls.Label {
            visible: hideIcon.checked && !inTray && !onDesktop
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            text: i18nc("@info", "To get back to these settings, right-click the panel and enter the edit mode; the icon shows up there.")
        }
    }
}
