/*
 * Cold gas thrusters near the top of a stage. They blow on the side away from which the top is being
 * turned, so the first one starts a turn and the other one stops it. The origin is in the axis of the stage.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick

Item {
    id: jets

    property real t: 0
    // How hard the stage is being turned, in degrees per second squared; clockwise is above 0
    property real twist: 0
    // Less than this is left to the fins
    property real least: 4
    // Half of the width of the stage, and how far the gas reaches
    property real half: 2.2
    property real reach: 34

    Repeater {
        model: [-1, 1]
        ShaderEffect {
            required property int modelData
            readonly property real t: jets.t
            readonly property real power: {
                const x = Math.max(0, Math.min(1, (-modelData * jets.twist - jets.least) / 26));
                return x * x * (3 - 2 * x);
            }
            visible: power > 0.02
            x: modelData * jets.half
            y: -height / 2
            width: jets.reach
            height: 0.65 * jets.reach
            fragmentShader: "../shaders/jet.frag.qsb"
            transform: Scale { xScale: modelData }
        }
    }
}
