/*
 * What is left of a rocket that has just blown up over the desktop: the fire, the torn parts, the burning
 * pieces, and the capsule with a crew that gets away from it. Everything is a function of the age.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import "rockets.js" as Rockets

Item {
    id: wreck

    // As in Flight.qml, and what of it blew up: "all", "first" or "upper"
    property string rocket: "falcon"
    property string what: "all"
    // In the air, so nothing falls on the ground
    property bool air: false
    property real age: 0
    // Pixels for one unit of Parts.qml
    property real grain: 2.6
    // The engines at that moment, how far it was tilted, and the ground; in pixels
    property point base
    property real turn: 0
    property real floor: 0

    readonly property real sine: Math.sin(turn * Math.PI / 180)
    readonly property real cosine: Math.cos(turn * Math.PI / 180)
    // Lengths of both stages, power of the whole rocket on the pad and when the fuel on the ground goes off,
    // as in Rocket.qml
    readonly property var look: Rockets.look(rocket)
    // How much the escape tower pulls off, 0 without one
    readonly property real rescued: rocket === "sls" ? 17.4 : look?.escape ?? 0
    readonly property bool solid: rocket === "sls" || look?.sides?.solid === true
    readonly property var spec: look ? { first: look.first, upper: look.upper, power: look.power, groundAt: look.groundAt, landed: 0.5 } : ({
        super: { first: 84, upper: 62, power: 1.1, groundAt: 0.55, landed: 0.68 },
        star: { first: 62, upper: 0, power: 1.1, groundAt: 0.55, landed: 0.62 },
        falcon: { first: 56.5, upper: 26.8, power: 0.68, groundAt: 1.1, landed: 0.5 },
        heavy: { first: 56.5, upper: 26.8, power: 0.85, groundAt: 0.9, landed: 0.5 },
        glenn: { first: 68, upper: 48.6, power: 0.95, groundAt: 0.8, landed: 0.62 },
        sls: { first: 90.7, upper: 27.8, power: 1.1, groundAt: 0.5, landed: 0.5 },
        electron: { first: 14.4, upper: 7, power: 0.3, groundAt: 0.7, landed: 0.3 }
    })[rocket]
    readonly property real groundAt: air ? 1000 : what === "first" ? 0.2 : spec.groundAt

    Component { id: superHeavy; Parts.SuperHeavy { } }
    Component { id: starship; Parts.Starship { transform: Scale { origin.x: 6; xScale: -1 } } }
    Component { id: falconFirst; Parts.FalconFirst { used: wreck.what === "first"; legs: used ? 1 : 0 } }
    Component { id: falconSide; Parts.FalconFirst { side: true } }
    Component { id: falconSecond; Parts.FalconSecond { } }
    Component { id: glennFirst; Parts.GlennFirst { legs: wreck.what === "first" ? 1 : 0 } }
    Component { id: glennSecond; Parts.GlennSecond { } }
    Component { id: slsCore; Parts.SlsCore { } }
    Component { id: slsBooster; Parts.SlsBooster { } }
    Component { id: slsUpper; Parts.SlsUpper { } }
    Component { id: madeFirst; Parts.MadeFirst { look: wreck.look } }
    Component { id: madeUpper; Parts.MadeUpper { look: wreck.look } }
    Component { id: madeSide; Parts.MadeSide { look: wreck.look } }
    Component { id: electronFirst; Parts.ElectronFirst { } }
    Component { id: electronSecond; Parts.ElectronSecond { } }

    // [component, its middle across, its lower end, width, height, what is cut off from its top]
    readonly property var whole: {
        const first = look ? [madeFirst, look.wide] : { super: [superHeavy, 12], star: [starship, 12], falcon: [falconFirst, 5], heavy: [falconFirst, 5],
            glenn: [glennFirst, 8.4], sls: [slsCore, 10], electron: [electronFirst, 2.2] }[rocket];
        const upper = look ? [madeUpper, look.wide] : { super: [starship, 12], falcon: [falconSecond, 5], heavy: [falconSecond, 5], glenn: [glennSecond, 8.4],
            sls: [slsUpper, 10], electron: [electronSecond, 2.2] }[rocket];
        const list = [];
        if (what !== "upper") {
            list.push([first[0], 0, 0, first[1], spec.first, 0]);
        }
        if (what !== "first" && upper) {
            list.push([upper[0], 0, what === "upper" ? 0 : spec.first, upper[1], spec.upper, what === "all" ? rescued : 0]);
        }
        if (what === "all" && rocket === "heavy") {
            list.push([falconSide, -5.4, 0, 5, 54, 0], [falconSide, 5.4, 0, 5, 54, 0]);
        } else if (what === "all" && rocket === "sls") {
            list.push([slsBooster, -7.3, 0, 4.4, 64, 0], [slsBooster, 7.3, 0, 4.4, 64, 0]);
        } else if (what === "all" && look?.sides) {
            const [wide, tall] = look.sides.size;
            list.push([madeSide, -look.sides.beside, 0, wide, tall, 0], [madeSide, look.sides.beside, 0, wide, tall, 0]);
        }
        return list;
    }
    readonly property var pieces: {
        const list = [];
        for (const [part, across, bottom, width, height, lost] of whole) {
            const left = height - lost;
            const count = across !== 0 ? 1 : Math.max(1, Math.min(3, Math.round(left / 26)));
            for (let i = 0; i < count; ++i) {
                const n = list.length;
                const u = (n * 0.618034 + 0.3) % 1, v = (n * 0.754878 + 0.6) % 1;
                const side = across !== 0 ? Math.sign(across) : n % 2 ? 1 : -1;
                list.push({
                    part: part, width: width, height: left / count, cut: lost + i * left / count,
                    across: across, up: bottom + left - (i + 0.5) * left / count,
                    // The fire runs down along the tanks; the top of the others stands a moment longer
                    after: air ? 0.07 * n : what === "first" ? 0.12 * i : across !== 0 ? 0.5
                        : bottom > 0 ? (rocket === "super" ? 0.2 * i : rocket === "electron" ? 1.1 : 1.9) : spec.groundAt + 0.3 * i,
                    speed: side * (air ? 12 + 26 * u : 7 + 14 * u),
                    rise: air ? 46 * (v - 0.35) : rocket === "super" && bottom > 0 ? 50 - 34 * i : across !== 0 && solid ? 36 : 5 * v,
                    spin: side * (air ? 50 + 110 * v : 22 + 60 * u)
                });
            }
        }
        return list;
    }

    // The parts of the rocket torn off
    // Nothing falls through the ground
    Item {
        id: above
        x: wreck.base.x - 3000; y: wreck.floor - height
        width: 6000; height: 3000
        clip: !wreck.air
        Repeater {
            model: wreck.pieces
            Item {
                id: piece
                required property var modelData
                readonly property real pull: 34
                readonly property real fromX: wreck.base.x + (modelData.across * wreck.cosine + modelData.up * wreck.sine) * wreck.grain
                readonly property real fromY: wreck.base.y + (modelData.across * wreck.sine - modelData.up * wreck.cosine) * wreck.grain
                readonly property real loose: Math.max(0, wreck.age - modelData.after)
                // Until it lies on the ground
                readonly property real down: wreck.air ? 1e6 : (modelData.rise + Math.sqrt(modelData.rise ** 2 + 2 * pull * Math.max(0, (wreck.floor - fromY) / wreck.grain - modelData.width / 2))) / pull
                readonly property real fly: Math.min(loose, down)
                width: modelData.width + 14
                height: modelData.height
                x: fromX + modelData.speed * fly * wreck.grain - width / 2 - above.x
                y: fromY + (pull * fly * fly / 2 - modelData.rise * fly) * wreck.grain - height / 2 - above.y
                scale: wreck.grain
                rotation: wreck.turn + modelData.spin * fly
                clip: true
                opacity: wreck.air ? 1 - Math.max(0, Math.min(1, (wreck.age - 4.5) / 2)) : 1 - Math.max(0, Math.min(1, (loose - down) / 1.5))
                visible: opacity > 0
                Loader {
                    x: 7
                    y: -piece.modelData.cut
                    sourceComponent: piece.modelData.part
                }
            }
        }
    }

    // Orion or Shenzhou with its crew gets away: the tower on the top pulls it off
    Item {
        id: orion
        readonly property real way: 75 * Math.min(wreck.age, 1) ** 2 + 150 * Math.max(0, wreck.age - 1)
        readonly property real up: wreck.spec.first + wreck.spec.upper - height / 2 + way
        visible: wreck.rescued > 0 && wreck.what === "all" && opacity > 0
        opacity: 1 - Math.max(0, Math.min(1, (wreck.age - 5) / 1.5))
        width: 10; height: wreck.rescued
        x: wreck.base.x + (orion.up * wreck.sine - 5 * wreck.age ** 2 / (1 + 0.25 * wreck.age)) * wreck.grain - width / 2
        y: wreck.base.y - orion.up * wreck.cosine * wreck.grain - height / 2
        rotation: wreck.turn - 9 * Math.min(wreck.age, 3)
        scale: wreck.grain
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                x: 5 + (wreck.look ? 0.8 : 1.4) * modelData - width / 2; y: wreck.look ? 4.8 : 7.4
                width: 1.8; height: 22 * (0.9 + 0.1 * Math.sin(wreck.age * 61)); radius: 0.9
                transformOrigin: Item.Top
                rotation: -14 * modelData
                opacity: 1 - Math.max(0, Math.min(1, (wreck.age - 1.5) / 0.6))
                antialiasing: true
                gradient: Gradient {
                    GradientStop { position: 0; color: "#fffbe8" }
                    GradientStop { position: 0.4; color: "#ffffc45a" }
                    GradientStop { position: 1; color: "#00ff9040" }
                }
            }
        }
        Item {
            width: 10; height: orion.height
            clip: true
            Loader { active: wreck.rocket === "sls"; sourceComponent: slsUpper }
            Loader { active: wreck.look !== null; x: 5 - width / 2; sourceComponent: madeUpper }
        }
    }

    // The fire and the smoke, see shaders/blast.frag
    ShaderEffect {
        // Its glow is always the same size, so the little Electron needs a smaller picture with more power
        readonly property real unit: wreck.rocket === "electron" ? 3.6 : wreck.grain
        readonly property real larger: wreck.grain / unit
        // Below it there has to be room for the glow
        readonly property real under: wreck.air ? 160 : 8
        readonly property real reach: larger * (wreck.what === "first" ? 0.6 * wreck.spec.first
            : wreck.what === "upper" ? 0.85 * wreck.spec.upper : wreck.air ? wreck.spec.first + 0.5 * wreck.spec.upper : wreck.spec.first + 0.2 * wreck.spec.upper)
        readonly property real age: wreck.age
        readonly property real groundAt: wreck.groundAt
        readonly property real power: larger * (wreck.what === "first" ? wreck.spec.landed : wreck.spec.power * (wreck.what === "upper" ? 0.68 : wreck.air ? 0.95 : 1))
        readonly property size size: Qt.size(width, height)
        readonly property point base: Qt.point(0, under)
        readonly property point tip: Qt.point(reach * wreck.sine, under + reach * wreck.cosine)
        width: 290
        height: 320 + (wreck.air ? 160 : 0)
        x: wreck.base.x - width / 2 * unit
        y: wreck.base.y + (under - height) * unit
        scale: unit
        transformOrigin: Item.TopLeft
        visible: age > 0
        fragmentShader: Qt.resolvedUrl("../shaders/blast.frag.qsb")
    }
}
