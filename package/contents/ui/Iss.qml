/*
 * The International Space Station from above, flying upwards
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: iss

    // Lit by the Sun and seen from a dark place: draw it bright, with a glow
    property bool bright: true

    implicitWidth: 110
    implicitHeight: 70

    Shape {
        anchors.centerIn: parent
        width: parent.width * 1.7
        height: width
        opacity: iss.bright ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 2000 } }
        ShapePath {
            id: glow
            readonly property real r: iss.width * 0.85
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: glow.r; centerY: glow.r; centerRadius: glow.r
                focalX: centerX; focalY: centerY
                GradientStop { position: 0; color: "#70fff2cf" }
                GradientStop { position: 0.45; color: "#24fff2cf" }
                GradientStop { position: 1; color: "#00fff2cf" }
            }
            PathAngleArc { centerX: glow.r; centerY: glow.r; radiusX: glow.r; radiusY: glow.r; startAngle: 0; sweepAngle: 360 }
        }
    }

    component Part: Rectangle {
        antialiasing: true
    }

    Item {
        width: 110
        height: 70
        anchors.centerIn: parent
        scale: iss.width / 110
        opacity: iss.bright ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 2000 } }

        // Four pairs of solar arrays
        Repeater {
            model: [2, 17, 82, 97]
            Item {
                required property real modelData
                x: modelData
                width: 11
                height: 70
                Repeater {
                    model: [0, 39]
                    Part {
                        required property real modelData
                        y: modelData
                        width: 11
                        height: 31
                        color: "#d9983a"
                        Part { x: 5; width: 1; height: 31; color: "#8a5a1c" }
                    }
                }
            }
        }
        // Truss
        Part { y: 33.5; width: 110; height: 3; color: "#c3c9d1" }
        // Radiators
        Part { x: 36; y: 38; width: 6; height: 20; color: "#f4f6f8" }
        Part { x: 68; y: 38; width: 6; height: 20; color: "#f4f6f8" }
        // Modules
        Part { x: 50.5; y: 10; width: 9; height: 54; radius: 4; color: "#e4e8ed" }
        Part { x: 40; y: 15; width: 30; height: 8; radius: 4; color: "#d3d9e0" }
        // The small arrays of the Russian segment
        Part { x: 38; y: 60; width: 11; height: 4; color: "#5d7fb8" }
        Part { x: 61; y: 60; width: 11; height: 4; color: "#5d7fb8" }
    }
}
