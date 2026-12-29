/*
 * A tall lattice tower with arms that let the rocket go.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: gantry
    property real tall: 110
    property color steel: "#3c4753"
    // [height, length] of each arm, and how far they have let the rocket go
    property var arms: []
    property real away: 0
    width: 13
    height: tall
    readonly property string bracing: {
        let path = "";
        for (let y = 2; y < tall - 6; y += 13) {
            path += "M1 " + y + " L12 " + (y + 13) + " M12 " + y + " L1 " + (y + 13) + " M1 " + y + " H12 ";
        }
        return path;
    }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: Qt.lighter(gantry.steel, 1.35); strokeWidth: 1.1; fillColor: "transparent"; PathSvg { path: gantry.bracing } }
        ShapePath { strokeColor: gantry.steel; strokeWidth: 2.4; fillColor: "transparent"; PathSvg { path: "M1.2 0 V" + gantry.tall + " M11.8 0 V" + gantry.tall + " M0 1 H13 M6.5 0 V-9" } }
    }
    Repeater {
        model: gantry.arms
        Rectangle {
            required property var modelData
            readonly property real reach: modelData[1] * (1 - 0.75 * gantry.away)
            x: -reach; y: gantry.tall - modelData[0]
            width: reach; height: 2.2
            color: gantry.steel; antialiasing: true
        }
    }
}
