/*
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import "launches.js" as Launches

// The list of the next launches. It shows only what the widget has downloaded for the animations
// and never asks for anything itself.
PlasmaExtras.Representation {
    id: schedule

    property var flights: []
    // When the list came from the database
    property double updated: 0
    property bool anyRocket: true
    property var iss: []
    // Function that writes the planned time of a flight as precisely as it is known
    property var timeOf
    property bool inTray: false
    property bool opened: false
    property bool officialStream: false
    // A stream has been opened in the browser
    signal watching()

    // Set only when it is really different, or the list would jump to its beginning
    property var shown: []
    function update() {
        const list = Launches.listed(flights, now);
        if (JSON.stringify(list) !== JSON.stringify(shown)) {
            shown = list;
        }
    }
    onFlightsChanged: update()
    onNowChanged: update()

    property double now: Date.now()
    onOpenedChanged: now = Date.now()
    Timer {
        interval: 10000
        repeat: true
        running: schedule.opened
        onTriggered: schedule.now = Date.now()
    }

    function remaining(flight) {
        if (flight.flown) {
            return flight.failed ? i18nc("@info the launch", "failed") : i18nc("@info the launch", "launched");
        }
        const time = Launches.countdown(flight, now);
        if (!time) {
            return Launches.exact(flight) ? i18nc("@info the planned time of the launch is over", "due now") : "";
        }
        const [days, hours, minutes] = time;
        return days > 0 ? i18nc("@info time to the launch", "in %1 d %2 h", days, hours)
            : hours > 0 ? i18nc("@info time to the launch", "in %1 h %2 min", hours, minutes)
            : i18nc("@info time to the launch", "in %1 min", minutes);
    }

    collapseMarginsHint: true
    // Page would take it from the list, and the list is as wide as the page
    implicitWidth: Layout.preferredWidth
    implicitHeight: Layout.preferredHeight
    Layout.minimumWidth: Kirigami.Units.gridUnit * 16
    Layout.minimumHeight: Kirigami.Units.gridUnit * 14
    Layout.preferredWidth: Kirigami.Units.gridUnit * 22
    Layout.preferredHeight: Kirigami.Units.gridUnit * 24

    header: PlasmaExtras.PlasmoidHeading {
        // The tray writes the name of the widget itself
        visible: !schedule.inTray
        height: visible ? implicitHeight : 0
        contentItem: Kirigami.Heading {
            level: 1
            text: Plasmoid.title
            elide: Text.ElideRight
        }
    }

    contentItem: PlasmaComponents.ScrollView {
        PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff

        ListView {
            id: list
            model: schedule.shown
            clip: true
            topMargin: Kirigami.Units.smallSpacing
            bottomMargin: Kirigami.Units.smallSpacing

            delegate: PlasmaComponents.ItemDelegate {
                id: row
                required property var modelData
                readonly property var parts: modelData.name.split(/: (.*)/)
                width: ListView.view.width
                // Where to watch it, known from about an hour before the launch
                readonly property var stream: modelData.kosmonautix ?? modelData.streams?.[schedule.officialStream ? "official" : "open"] ?? null
                readonly property string watchText: stream ? i18nc("@info:tooltip %1 is a company or a channel, %2 a web site", "Watch in the browser: %1, %2", stream.by, stream.site) : ""
                hoverEnabled: stream !== null
                down: stream ? undefined : false
                focusPolicy: stream ? Qt.StrongFocus : Qt.NoFocus
                Accessible.description: watchText
                onClicked: {
                    if (stream) {
                        Qt.openUrlExternally(stream.url);
                        schedule.watching();
                    }
                }
                PlasmaComponents.ToolTip.text: watchText
                PlasmaComponents.ToolTip.visible: hovered && stream !== null
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay

                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            // "Falcon 9: USSF-494" is the rocket and its mission
                            text: row.parts[1] ?? row.modelData.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: row.parts[1] ? i18nc("@info rocket and planned time", "%1 · %2", row.parts[0], schedule.timeOf(row.modelData))
                                : schedule.timeOf(row.modelData)
                            textFormat: Text.PlainText
                            font: Kirigami.Theme.smallFont
                            opacity: 0.7
                            elide: Text.ElideRight
                        }
                    }
                    PlasmaComponents.Label {
                        text: schedule.remaining(row.modelData)
                        visible: text !== ""
                    }
                    Kirigami.Icon {
                        visible: row.stream !== null
                        source: "media-playback-start-symbolic"
                        implicitWidth: Kirigami.Units.iconSizes.small
                        implicitHeight: implicitWidth
                    }
                }
            }

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 4
                visible: list.count === 0
                text: !schedule.anyRocket ? i18nc("@info:placeholder", "All rockets are turned off in the settings")
                    : schedule.updated > 0 ? i18nc("@info:placeholder", "No launch is planned")
                    : i18nc("@info:placeholder", "Waiting for the list of launches")
            }
        }
    }

    footer: PlasmaExtras.PlasmoidHeading {
        position: PlasmaComponents.ToolBar.Footer
        contentItem: ColumnLayout {
            spacing: 0
            Repeater {
                model: schedule.iss
                PlasmaComponents.Label {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.smallSpacing
                    text: modelData
                    wrapMode: Text.WordWrap
                }
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                visible: schedule.updated > 0 && schedule.anyRocket
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                elide: Text.ElideRight
                text: i18nc("@info", "Launch Library 2, updated %1", new Date(schedule.updated).toLocaleString(Qt.locale(), Locale.ShortFormat))
            }
        }
    }
}
