/*
 * The tower of Starship, Mechazilla: 176 units high, the arms reach to the left. The one in front of the
 * rocket has to be added over it.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: tower

    // 0 = arms open, 1 = closed
    property real grip: 1
    property color steel: "#1d2936"
    property color web: "#33455a"
    property color edge: "#5f7a96"
    property color far: "#3d5066"

    readonly property string bracing: {
        let path = "";
        for (let y = 0; y < 176; y += 22) {
            path += "M2 " + y + " L19 " + (y + 22) + " M19 " + y + " L2 " + (y + 22) + " M2 " + (y + 11) + " H19 ";
        }
        return path;
    }

    // A horizontal truss with a strut. The arms swing to the sides, so from here an open one only looks shorter.
    component Arm: Shape {
        property real grip: 1
        property color steel: "#18222d"
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: 0.72 + 0.28 * grip }
        ShapePath {
            strokeColor: steel; strokeWidth: 1.4; fillColor: "transparent"
            PathSvg { path: "M-52 1 L-49 8 L-44 1 L-38 8 L-32 1 L-26 8 L-20 1 L-14 8 L-8 1 M-22 8 L-6 23" }
        }
        ShapePath {
            strokeColor: "transparent"; fillColor: steel
            PathSvg { path: "M-54 0 H0 V2.4 H-54 Z M-50 7 H0 V9 H-50 Z M-52 0 H-50 V9 H-52 Z M-9 -3 H2 V26 H-4 L-9 9 Z" }
        }
    }

    Arm { y: 44; grip: tower.grip; steel: tower.far }
    Shape {
        preferredRendererType: Shape.CurveRenderer
        // Bracing
        ShapePath {
            strokeColor: tower.web; strokeWidth: 1.5; fillColor: "transparent"
            PathSvg { path: tower.bracing }
        }
        // Columns, floors, the crane on the top and the arm for the propellants on the right
        ShapePath {
            strokeColor: "transparent"; fillColor: tower.steel
            PathSvg { path: "M0 0 H4.5 V176 H0 Z M16.5 0 H21 V176 H16.5 Z M-13 -1 H22 V3 H-13 Z M-13 8 H0 V10.5 H-13 Z M-13 0 H-11 V10 H-13 Z M0 21 H21 V23 H0 Z M0 64 H21 V66 H0 Z M0 108 H21 V110 H0 Z M0 152 H21 V154 H0 Z" }
        }
        ShapePath {
            strokeColor: tower.steel; strokeWidth: 1.3; fillColor: "transparent"
            PathSvg { path: "M-12 1 L-6 9 L0 1 M10 -1 V-15 M-6 9 V42 M21 104 H33 V116 L21 124 M21 104 L33 116 M21 116 H33" }
        }
        // Light edges, so that the columns stand out
        ShapePath {
            strokeColor: tower.edge; strokeWidth: 0.7; fillColor: "transparent"
            PathSvg { path: "M0.4 0 V176 M16.9 0 V176" }
        }
    }
}
