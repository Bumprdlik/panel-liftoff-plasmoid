/*
 * The animations of the rockets. Everything is a function of the time t, so any moment can be drawn.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: scene

    // "starship", "falcon", "heavy", "glenn", "sls" or "electron" followed by "Launch", "Rud" (explosion on the pad),
    // "Break" (on the way up) or "Fail" (the upper stage after the separation),
    // "booster" or "ship" (of Starship) followed by "Catch", "Splash" or "Loss",
    // "falcon" or "glenn" followed by "Drone" (drone ship), "Splash" or "Loss", "falconLand", "heavySides",
    // "electron" followed by "Heli", "Drop" or "Splash", see Recovery.qml
    property string act: "starshipLaunch"
    // Seconds from the start of the animation
    property real t: 0
    readonly property real duration: act.endsWith("Launch") ? partAt + 6 : broken ? boom + 9 : failed ? partAt + 10 : act.endsWith("Rud") ? 17 : deckLoss || recovering ? 26 : 24
    // In a horizontal panel the rocket flies to the right, or to the left when mirrored
    property bool vertical: true
    property bool mirrored: false
    property real size: 1
    // The sky and the sea. Without them only a strip of the ground is left, so that the icons under the scene can be seen
    property bool backdrop: true

    readonly property bool broken: act.endsWith("Break")
    readonly property bool failed: act.endsWith("Fail")
    readonly property bool launching: (act.endsWith("Launch") || broken || failed) && !standing
    // Only stands on the pad and waits
    property bool standing: false
    property string padKind: "starship"
    readonly property string kind: standing ? padKind : /^(falcon|heavy|glenn|sls|electron)/.exec(act)?.[0] ?? "starship"
    readonly property bool starship: kind === "starship"
    // Heights in units of 0.84 m: the first stage, the rest, and the room along the panel; the power
    // of an explosion on the pad and when the fuel on the ground goes off
    readonly property var spec: ({
        starship: { first: 84, upper: 62, need: 205, power: 1.1, groundAt: 0.55 },
        falcon: { first: 56.5, upper: 26.8, need: 150, power: 0.68, groundAt: 1.1 },
        heavy: { first: 56.5, upper: 26.8, need: 150, power: 0.85, groundAt: 0.9 },
        glenn: { first: 68, upper: 48.6, need: 180, power: 0.95, groundAt: 0.8 },
        sls: { first: 90.7, upper: 27.8, need: 180, power: 1.1, groundAt: 0.5 },
        electron: { first: 14.4, upper: 7, need: recovering ? 168 : 110, power: 0.3, groundAt: 0.7 }
    })[kind]
    // When the side boosters come off and when the stages part
    readonly property bool sided: kind === "heavy" || kind === "sls"
    // At about a third of the way, but in a short panel not before the engines are above the tower
    readonly property real sideAt: !sided ? Infinity : Math.max(11.5, Math.min(partAt - 1.5, 5.5 + Math.sqrt(2 * ((kind === "sls" ? 150 : 92) - 14) / acceleration)))
    readonly property real partAt: kind === "glenn" ? 17 : kind === "sls" ? 16 : 15
    readonly property bool rud: act.endsWith("Rud") && !standing
    // Lost on the drone ship
    readonly property bool deckLoss: act === "falconLoss" || act === "glennLoss"
    readonly property bool onDrone: landing && (act.endsWith("Drone") || deckLoss)
    readonly property bool twins: landing && act === "heavySides"
    readonly property bool onLand: landing && (act === "falconLand" || twins)
    // Under a parachute. The camera is closer there, or there would be nothing to see.
    readonly property bool recovering: landing && kind === "electron"
    readonly property bool isShip: act.startsWith("ship")
    readonly property bool caught: act.endsWith("Catch")
    readonly property bool lost: act.endsWith("Loss")
    readonly property bool landing: !launching && !standing && !rud

    // When it blows up. A lost Falcon first falls over on the deck.
    readonly property real boom: standing ? Infinity : rud ? 4 : broken ? Math.min(12, sideAt - 0.7) : failed ? partAt + 1.6 : deckLoss ? 16.9 : lost ? 15 : Infinity
    readonly property real blown: Math.max(0, t - boom)
    readonly property real toppled: deckLoss ? 54 * Math.max(0, Math.min(1.1, (t - 14.9) / 2)) ** 2 : 0

    // The scene is drawn upright, 120 units wide, and then scaled and turned
    // A thin panel is filled, a thick one only partly.
    readonly property real thickness: vertical ? width : height
    readonly property real fullUnit: Math.max(0.1, Math.min(thickness / 116, Math.max(thickness * 0.58, Math.min(thickness, 56)) / 120 * size)) * (recovering ? 2.2 : 1)
    // Smaller when there is not enough room along the panel
    property real limit: Infinity
    readonly property real unit: Math.max(0.1, Math.min(fullUnit, limit / spec.need))
    readonly property real wide: thickness / unit
    // The room that the tower needs along the panel
    readonly property real room: spec.need * unit
    readonly property real fullRoom: spec.need * fullUnit
    readonly property real tall: (vertical ? height : width) / unit

    // 0 before a, 1 after b, smooth between
    function ramp(a, b, time = t) {
        const x = Math.max(0, Math.min(1, (time - a) / (b - a)));
        return x * x * (3 - 2 * x);
    }

    // How hard something is turned by "angle" with ramp(a, b), in degrees per second squared
    function twist(angle, a, b) {
        const x = (t - a) / (b - a);
        return x <= 0 || x >= 1 ? 0 : angle * 6 * (1 - 2 * x) / ((b - a) * (b - a));
    }

    // Flight up: ignition at 4 s, liftoff at 5.5 s, stages part at 60 % of the height
    readonly property real partHeight: tall * 0.6
    readonly property real acceleration: 2 * partHeight / ((partAt - 5.5) * (partAt - 5.5))
    readonly property real partSpeed: acceleration * (partAt - 5.5)
    readonly property real apart: Math.max(0, t - partAt)
    // Where the engines of the exploding part are at that moment
    readonly property real blownAt: broken ? climbAt(boom) : climbAt(partAt) + partSpeed * 1.6 + firstLength + 0.9 * acceleration * 1.6 * 1.6
    readonly property real climb: launching ? climbAt(t) : 14
    function climbAt(time) {
        const rise = Math.max(0, time - 5.5);
        return 14 + (time > partAt ? partHeight + partSpeed * (time - partAt) : acceleration * rise * rise / 2);
    }

    // Flight down: from 2 s it falls at a steady speed, held back by the air. The engines start as
    // late as 11.5 s and stop it at 15 s; the height where that happens makes the speeds meet.
    readonly property real brakeAt: 11.5
    readonly property real target: caught ? (isShip ? 96 : 60) : onDrone ? 28.6 : onLand ? 15 : 6
    readonly property real firstLength: twins ? 54 : spec.first
    readonly property real drop: tall + 30 - target
    readonly property real brakeHeight: drop * (15 - brakeAt) / (2 * (brakeAt - 2) + 15 - brakeAt)
    function sinkAt(time) {
        return time < brakeAt ? target + drop - (drop - brakeHeight) * Math.max(0, time - 2) / (brakeAt - 2)
            : target + brakeHeight * Math.pow(1 - Math.min(1, (time - brakeAt) / (15 - brakeAt)), 2);
    }

    component Steel: Rectangle {
        antialiasing: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#767d84" }
            GradientStop { position: 0.4; color: "#eceae4" }
            GradientStop { position: 1; color: "#7c8288" }
        }
    }

    // Hangs from its top edge; the length flickers
    component Flame: Item {
        id: flame
        property real power: 0
        property real wide: 1
        property real reach: 46
        property color hot: "#ffd9a0"
        property color middle: "#e0ff9a4a"
        property color end: "#00c050a0"
        visible: power > 0
        width: 12
        height: reach * power * (0.88 + 0.12 * Math.sin(scene.t * 71) * Math.sin(scene.t * 47))
        transform: Scale { origin.x: 6; xScale: flame.wide }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 13; height: parent.height; radius: 6
            gradient: Gradient {
                GradientStop { position: 0; color: flame.hot }
                GradientStop { position: 0.35; color: flame.middle }
                GradientStop { position: 1; color: flame.end }
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 6; height: parent.height * 0.55; radius: 3
            gradient: Gradient {
                GradientStop { position: 0; color: "#ffffff" }
                GradientStop { position: 1; color: "#00dfe8ff" }
            }
        }
    }

    component Booster: Item {
        property alias flame: boosterFlame.power
        width: 12
        height: 84
        Flame { id: boosterFlame; anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
        Steel { width: 12; height: 84 }
        Rectangle { y: 0; width: 12; height: 4; color: "#5a626b" }
        // Grid fins
        Rectangle { x: -6; y: 7; width: 6; height: 5; color: "#6b747e"; antialiasing: true }
        Rectangle { x: 12; y: 7; width: 6; height: 5; color: "#6b747e"; antialiasing: true }
        Rectangle { y: 40; width: 12; height: 0.8; color: "#7a828b" }
        // Chines along the lower half, and the engines
        Rectangle { x: -1.8; y: 50; width: 2.6; height: 30; radius: 1; color: "#77705f"; antialiasing: true }
        Rectangle { x: 11.2; y: 50; width: 2.6; height: 30; radius: 1; color: "#77705f"; antialiasing: true }
        Rectangle { x: 0; y: 80; width: 12; height: 4; color: "#2e353c"; antialiasing: true }
    }

    component Ship: Item {
        property alias flame: shipFlame.power
        // Glow of the heat shield in the thin air high above
        property real heat: 0
        property alias twist: shipJets.twist
        width: 12
        height: 62
        Jets { id: shipJets; x: 6; y: 9; half: 4; reach: 42; least: 14; t: scene.t }
        Flame { id: shipFlame; anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
        Rectangle {
            x: -13; y: -4; width: 20; height: 70; radius: 10
            opacity: parent.heat * (0.85 + 0.15 * Math.sin(scene.t * 23))
            visible: opacity > 0
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#00ff5a3c" }
                GradientStop { position: 0.45; color: "#c0ff7a4a" }
                GradientStop { position: 1; color: "#ffffd0b0" }
            }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // Flaps
            ShapePath {
                fillColor: "#2b3138"; strokeColor: "transparent"
                PathSvg { path: "M1 11 L-5 18 V24 H1 Z M11 11 L17 18 V24 H11 Z M1 44 L-7 53 V61 H1 Z M11 44 L19 53 V61 H11 Z" }
            }
            // Body, with the dark heat shield on one side
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0; x2: 12
                    GradientStop { position: 0; color: "#1f242a" }
                    GradientStop { position: 0.42; color: "#2b3138" }
                    GradientStop { position: 0.46; color: "#f1f4f7" }
                    GradientStop { position: 1; color: "#87909a" }
                }
                PathSvg { path: "M0 62 V20 C0 9 3 3 6 0 C9 3 12 9 12 20 V62 Z" }
            }
        }
    }

    // The first stage of whichever rocket it is
    component First: Item {
        id: first
        property real flame: 0
        // 0 = legs folded, 1 = legs out
        property real legs: 0
        property bool used: false
        // A side booster of Falcon Heavy
        property bool side: false
        property alias twist: firstJets.twist
        width: 12
        height: side ? 54 : scene.spec.first
        Jets {
            id: firstJets
            x: 6
            y: scene.starship ? 2.5 : scene.kind === "glenn" ? 10 : first.side ? 5 : 3.8
            half: scene.starship ? 5.8 : scene.kind === "glenn" ? 4 : 2.2
            reach: scene.starship ? 42 : 34
            least: 14
            t: scene.t
        }
        Flame {
            visible: !scene.starship && power > 0
            anchors.top: parent.bottom
            power: first.flame
            // Kerosene, methane, or hydrogen, which hardly shows
            wide: scene.kind === "glenn" ? 0.72 : scene.kind === "sls" ? 0.75 : scene.kind === "electron" ? 0.2 : 0.44
            reach: scene.kind === "glenn" ? 44 : scene.kind === "sls" ? 20 : scene.kind === "electron" ? 15 : 34
            hot: scene.kind === "glenn" ? "#f6e6ff" : scene.kind === "sls" ? "#fff0dc" : "#ffd9a0"
            middle: scene.kind === "glenn" ? "#d8bc8cff" : scene.kind === "sls" ? "#90b8c8ff" : "#e0ff9a4a"
            end: scene.kind === "glenn" ? "#006a60ff" : scene.kind === "sls" ? "#0090b0ff" : "#00c05030"
        }
        Loader {
            active: scene.starship
            sourceComponent: Booster { flame: first.flame }
        }
        Loader {
            x: 3.5
            active: scene.kind === "falcon" || scene.kind === "heavy"
            sourceComponent: Parts.FalconFirst { legs: first.legs; used: first.used; side: first.side }
        }
        Loader {
            x: 1.8
            active: scene.kind === "glenn"
            sourceComponent: Parts.GlennFirst { legs: first.legs }
        }
        Loader {
            x: 1
            active: scene.kind === "sls"
            sourceComponent: Parts.SlsCore { }
        }
        Loader {
            x: 4.9
            active: scene.kind === "electron"
            sourceComponent: Parts.ElectronFirst { }
        }
    }

    // What flies on after the separation
    component Upper: Item {
        id: upper
        property real flame: 0
        width: 12
        height: scene.spec.upper
        Flame {
            visible: !scene.starship && power > 0
            anchors.top: parent.bottom
            power: upper.flame
            wide: scene.kind === "glenn" ? 0.6 : scene.kind === "electron" ? 0.17 : 0.4
            reach: scene.kind === "electron" ? 12 : 34
            middle: scene.kind === "glenn" || scene.kind === "sls" ? "#a0a8c8ff" : "#e0ff9a4a"
            end: scene.kind === "glenn" || scene.kind === "sls" ? "#0080a0ff" : "#00c05030"
        }
        Loader {
            active: scene.starship
            sourceComponent: Ship { flame: upper.flame }
        }
        Loader {
            x: 3.5
            active: scene.kind === "falcon" || scene.kind === "heavy"
            sourceComponent: Parts.FalconSecond { }
        }
        Loader {
            x: 1.8
            active: scene.kind === "glenn"
            sourceComponent: Parts.GlennSecond { }
        }
        Loader {
            x: 1
            active: scene.kind === "sls"
            sourceComponent: Parts.SlsUpper { }
        }
        Loader {
            x: 4.9
            active: scene.kind === "electron"
            sourceComponent: Parts.ElectronSecond { }
        }
    }

    // One of the two side boosters. Those of Falcon turn around and fly back, those of SLS only fall.
    component Side: Item {
        id: side
        property int direction: 1
        readonly property bool solid: scene.kind === "sls"
        readonly property real off: scene.launching ? Math.max(0, scene.t - scene.sideAt) : 0
        readonly property real speed: scene.acceleration * (scene.sideAt - 5.5)
        width: 12
        height: solid ? 64 : 54
        // Leans out without touching the core
        x: 50 + direction * ((solid ? 7.3 : 5.4) + 5 * off + 1.5 * off * off + height / 2 * Math.abs(Math.sin(rotation * Math.PI / 180)))
        y: scene.tall - (off > 0 ? scene.climbAt(scene.sideAt) + speed * (off - off * off / 4.8) : scene.climb) - height
        rotation: direction * (solid ? 9 * off + 9 * off * off : 172 * scene.ramp(scene.sideAt + 0.5, scene.sideAt + 2.3))
        opacity: 1 - scene.ramp(scene.sideAt + 2.8, scene.sideAt + 4.2)
        visible: opacity > 0
        Flame {
            anchors.top: parent.bottom
            wide: side.solid ? 0.5 : 0.44
            reach: side.solid ? 52 : 34
            hot: side.solid ? "#fffbe8" : "#ffd9a0"
            middle: side.solid ? "#ffffc45a" : "#e0ff9a4a"
            end: side.solid ? "#30ff9040" : "#00c05030"
            power: !scene.launching ? 0 : side.off === 0 ? (side.solid ? scene.ramp(5.1, 5.5) : scene.ramp(4, 5.2) * (0.8 + 0.4 * scene.ramp(5.5, 9)))
                : side.solid ? 0.35 * (1 - scene.ramp(scene.sideAt, scene.sideAt + 0.8))
                : 0.6 * scene.ramp(scene.sideAt + 1.6, scene.sideAt + 2) * (1 - scene.ramp(scene.sideAt + 3.2, scene.sideAt + 4))
        }
        Jets { visible: !side.solid; x: 6; y: 5; t: scene.t; twist: scene.launching ? scene.twist(side.direction * 172, scene.sideAt + 0.5, scene.sideAt + 2.3) : 0 }
        Loader { x: 3.5; active: scene.kind === "heavy"; sourceComponent: Parts.FalconFirst { side: true } }
        Loader { x: 3.8; active: scene.kind === "sls"; sourceComponent: Parts.SlsBooster { } }
    }

    // A tall lattice tower with arms that let the rocket go
    component Gantry: Item {
        id: gantry
        property real tall: 110
        property color steel: "#3c4753"
        property var arms: []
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
                readonly property real reach: modelData[1] * (scene.launching ? 1 - 0.75 * scene.ramp(4.3, 5.4) : 1)
                x: -reach; y: gantry.tall - modelData[0]
                width: reach; height: 2.2
                color: gantry.steel; antialiasing: true
            }
        }
    }

    // A part that comes down on its engines. Several can come, each at its own time and place.
    component Lander: Item {
        id: lander
        property real late: 0
        property real shift: 0
        // From which side it comes
        property int from: -1
        readonly property real time: scene.t - late
        function r(a, b) { return scene.ramp(a, b, time); }
        readonly property real length: scene.isShip ? 62 : scene.firstLength
        visible: scene.landing && !scene.recovering
        // Comes from the side and slides to its place at the end. The boosters lean on the air
        // and glide on it.
        x: 50 + shift + from * ((scene.starship ? 24 : 14) * (1 - r(12.2, 14.4)) + (scene.isShip ? 0 : 12 * (1 - Math.min(1, time / 12))))
        y: scene.tall - scene.sinkAt(time) - length
        width: 12
        height: length
        transformOrigin: Item.Bottom
        function leanAt(time) {
            return (scene.isShip ? 0 : (from * (scene.starship ? 20 : scene.kind === "glenn" ? 13 : 9) + 2 * Math.sin(time * 1.7)) * (1 - scene.ramp(11.8, 13, time)))
                - from * 5 * scene.ramp(12.4, 13.1, time) * (1 - scene.ramp(13.2, 14.4, time));
        }
        // The ship falls on its belly to brake in the air; the engines swing it upright at the last moment
        function bellyAt(time) {
            return (3 * Math.sin(time * 1.9) - 86) * (1 - (scene.lost ? 0.6 : 1) * scene.ramp(11.2, 12.7, time));
        }
        // On the ground there is nothing to turn any more
        readonly property real twist: {
            const at = scene.isShip ? bellyAt : leanAt;
            return time > 14.6 ? 0 : (at(time + 0.1) - 2 * at(time) + at(time - 0.1)) / 0.01;
        }
        rotation: leanAt(time)
            - (scene.lost ? scene.toppled : scene.caught || scene.onLand || scene.onDrone ? 0 : 84 * r(16, 18.6))
        opacity: scene.lost ? 1 - scene.ramp(scene.boom, scene.boom + 0.25) : scene.caught || scene.onLand || scene.onDrone ? 1 : 1 - r(18.4, 20.4)
        // A lost one has no landing burn worth the name
        readonly property real burn: r(11.1, 11.6) * (1 - r(15.4, 15.9)) * (scene.lost ? 0.3 : 1.1 - 0.4 * r(12.6, 13.6))
        Loader {
            active: !scene.isShip
            sourceComponent: First {
                used: true
                side: scene.twins
                legs: lander.r(12.9, 14.2)
                twist: lander.twist
                // Falcon and New Glenn also brake with the engines high above, before the thick air
                flame: scene.starship ? lander.burn : lander.burn * 0.8 + 0.6 * lander.r(3.4, 3.8) * (1 - lander.r(5.2, 5.6))
            }
        }
        Loader {
            active: scene.isShip
            sourceComponent: Ship {
                rotation: lander.bellyAt(lander.time)
                twist: lander.twist
                heat: 1 - lander.r(4.5, 7.5)
                flame: lander.burn
            }
        }
    }

    // Orion with its crew gets away from an explosion: the tower on the top pulls it off
    component Escape: Item {
        id: away
        // The height of the capsule at the moment of the explosion
        property real from: 0
        readonly property real age: scene.blown
        readonly property real way: 75 * Math.min(age, 1) ** 2 + 150 * Math.max(0, age - 1)
        visible: scene.kind === "sls" && age > 0 && opacity > 0
        x: 51 - 5 * age * age / (1 + 0.25 * age)
        y: scene.tall - from - 17.4 - way
        width: 10; height: 17.4
        rotation: -9 * Math.min(age, 3)
        opacity: 1 - scene.ramp(scene.boom + 4, scene.boom + 5.5)
        Repeater {
            model: [-1, 1]
            Flame {
                required property int modelData
                x: -1 + 1.6 * modelData; y: 7.4
                rotation: -14 * modelData
                transformOrigin: Item.Top
                wide: 0.16; reach: 22
                hot: "#fffbe8"; middle: "#ffffc45a"; end: "#00ff9040"
                power: 1 - scene.ramp(scene.boom + 1.5, scene.boom + 2)
            }
        }
        Item { width: 10; height: 17.4; clip: true; Parts.SlsUpper { } }
    }

    // The fire and the smoke, see shaders/blast.frag
    component Blast: ShaderEffect {
        property real age: 0
        property real groundAt: 1
        property real power: 1
        property size size: Qt.size(width, height)
        property point base
        property point tip
        visible: age > 0
        fragmentShader: Qt.resolvedUrl("../shaders/blast.frag.qsb")
    }

    // A part of the rocket torn off by the explosion: shows its content from the given cut down
    component Shard: Item {
        id: shard
        default property alias content: inner.data
        property real cut: 0
        // Seconds since it came loose, its speed (up is positive) and spin
        property real age: 0
        property real across: 0
        property real up: 0
        property real spin: 0
        readonly property real pull: 34
        readonly property real above: scene.tall - 34 - y - height / 2
        readonly property real down: (up + Math.sqrt(up * up + 2 * pull * Math.max(0, above))) / pull
        readonly property real fly: Math.max(0, Math.min(age, down))
        x: 36
        width: 40
        clip: true
        opacity: 1 - Math.max(0, Math.min(1, (age - down) / 1.5))
        transform: [
            Rotation { origin.x: 20; origin.y: shard.height / 2; angle: shard.spin * shard.fly },
            Translate { x: shard.across * shard.fly; y: shard.pull * shard.fly * shard.fly / 2 - shard.up * shard.fly }
        ]
        Item { id: inner; x: 14; y: -shard.cut; width: 12 }
    }

    // Small burning pieces that draw smoke behind them
    component Debris: Repeater {
        id: debris
        property real age: 0
        property real force: 1
        // Where they start, and the height of the ground
        property point from
        property real floor: 0
        Item {
            id: piece
            required property int index
            readonly property real u: (index * 0.618034) % 1
            readonly property real v: (index * 0.754878) % 1
            readonly property real across: (index % 2 ? 1 : -1) * (12 + 50 * u) * debris.force
            readonly property real up: (18 + 62 * v) * debris.force
            readonly property real down: (up + Math.sqrt(up * up + 68 * (debris.floor - debris.from.y))) / 34
            function px(a) { return debris.from.x + across * a; }
            function py(a) { return debris.from.y - up * a + 17 * a * a; }
            Repeater {
                model: 14
                Rectangle {
                    required property int index
                    readonly property real back: 0.035 * (index + 1)
                    readonly property real when: debris.age - back
                    readonly property real r: 0.8 + 0.16 * index
                    x: piece.px(when) - r; y: piece.py(when) - r
                    width: 2 * r; height: 2 * r; radius: r
                    color: index < 4 ? "#ff9a3c" : "#4a4543"
                    opacity: 0.42 - 0.028 * index
                    visible: when > 0 && when < piece.down
                }
            }
            Rectangle {
                readonly property real fly: Math.min(debris.age, piece.down)
                x: piece.px(fly) - width / 2; y: piece.py(fly) - height / 2
                width: 1.8 + 3 * piece.v; height: 1.4 + 1.6 * piece.u
                rotation: 400 * (piece.u - 0.5) * fly
                antialiasing: true
                color: piece.index % 3 ? "#ffc878" : "#5b626a"
                visible: debris.age > 0
                opacity: 1 - Math.max(0, Math.min(1, (debris.age - piece.down) / 1.2))
            }
        }
    }

    readonly property string bracing: {
        let path = "";
        for (let y = 0; y < 176; y += 22) {
            path += "M2 " + y + " L19 " + (y + 22) + " M19 " + y + " L2 " + (y + 22) + " M2 " + (y + 11) + " H19 ";
        }
        return path;
    }

    // One of the two arms, a horizontal truss with a strut. They swing to the sides, so from here
    // an open arm only looks shorter.
    component Arm: Shape {
        property bool front: true
        y: 44
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: 0.72 + 0.28 * tower.grip }
        ShapePath {
            strokeColor: front ? "#18222d" : "#3d5066"; strokeWidth: 1.4; fillColor: "transparent"
            PathSvg { path: "M-52 1 L-49 8 L-44 1 L-38 8 L-32 1 L-26 8 L-20 1 L-14 8 L-8 1 M-22 8 L-6 23" }
        }
        ShapePath {
            strokeColor: "transparent"; fillColor: front ? "#18222d" : "#3d5066"
            PathSvg { path: "M-54 0 H0 V2.4 H-54 Z M-50 7 H0 V9 H-50 Z M-52 0 H-50 V9 H-52 Z M-9 -3 H2 V26 H-4 L-9 9 Z" }
        }
    }

    component Smoke: Item {
        id: smoke
        // Seconds since the smoke started
        property real age: 0
        visible: age > 0 && age < 9
        Repeater {
            model: 14
            Rectangle {
                required property int index
                readonly property real turn: Math.sin(index * 12.9898) * 43758.5453 % 1
                readonly property real own: Math.max(0, smoke.age - Math.abs(turn) * 1.6)
                readonly property real r: 5 + 17 * (1 - Math.exp(-own / 2))
                x: (index - 6.5) * 7 * (1 - Math.exp(-own / 1.4)) - r
                y: -r * 0.8 - Math.abs(turn) * 10
                width: 2 * r; height: 2 * r; radius: r
                color: index % 3 ? "#e6e9ed" : "#c3c9d1"
                opacity: own > 0 ? 0.5 * Math.max(0, 1 - smoke.age / 9) : 0
            }
        }
    }

    Item {
        width: scene.wide
        height: scene.tall
        anchors.centerIn: parent
        scale: scene.unit
        rotation: scene.vertical ? 0 : scene.mirrored ? -90 : 90
        opacity: scene.standing ? 1 : scene.ramp(0, 1.2) * (1 - scene.ramp(scene.duration - 1.5, scene.duration))

        // The bay at dusk. It also keeps the dark tower visible on a dark panel and the bright rocket
        // on a light one.
        Item {
            anchors.bottom: parent.bottom
            width: scene.wide
            height: scene.spec.need + 10
            Rectangle {
                visible: scene.backdrop
                width: parent.width; height: parent.height - 84
                gradient: Gradient {
                    GradientStop { position: 0; color: "#006f8fb4" }
                    GradientStop { position: 0.3; color: "#d07f9cbd" }
                    GradientStop { position: 0.75; color: "#f0d3cdc6" }
                    GradientStop { position: 1; color: "#f6f3d3ae" }
                }
            }
            Rectangle {
                y: parent.height - height; width: parent.width; height: scene.backdrop ? 84 : 6
                gradient: Gradient {
                    GradientStop { position: 0; color: "#9db4c6" }
                    GradientStop { position: 0.2; color: "#6d92b1" }
                    GradientStop { position: 1; color: "#35597c" }
                }
            }
            // Glints on the water
            Repeater {
                model: scene.backdrop ? 26 : 0
                Rectangle {
                    required property int index
                    readonly property real depth: (index * 0.381966) % 1
                    x: (scene.recovering ? Math.abs(Math.sin(index * 12.9898) * 43758.5453 % 1) * scene.wide : (index * 61.8) % scene.wide) - width / 2
                    y: parent.height - 80 + 68 * depth
                    width: 5 + 11 * depth; height: 0.8 + 0.7 * depth
                    color: "#d9e6ef"
                    opacity: 0.38
                }
            }
            // The beach
            Rectangle {
                visible: !scene.landing || scene.caught || scene.onLand
                y: parent.height - height; width: parent.width; height: scene.backdrop ? 9 : 6
                gradient: Gradient {
                    GradientStop { position: 0; color: "#a59a83" }
                    GradientStop { position: 1; color: "#6e6553" }
                }
            }
            // Next to the fire everything else looks dark
            Rectangle {
                anchors.fill: parent
                visible: scene.backdrop && scene.blown > 0 && !scene.launching
                opacity: scene.ramp(scene.boom, scene.boom + 0.2) * (1 - scene.ramp(scene.boom + 2.2, scene.boom + 6.5))
                gradient: Gradient {
                    GradientStop { position: 0; color: "#00201008" }
                    GradientStop { position: 0.35; color: "#a0201008" }
                    GradientStop { position: 1; color: "#c0180c06" }
                }
            }
        }

        Item {
            id: stage
            // The rocket and the tower together are in the middle
            x: parent.width / 2 - 72
            width: 136
            height: parent.height

            // The tower, Mechazilla
            Item {
                id: tower
                x: 84
                y: parent.height - 176
                visible: scene.starship && (!scene.landing || scene.caught)
                // 0 = arms open, 1 = closed
                readonly property real grip: scene.launching ? 1 - scene.ramp(2.5, 4) : scene.landing ? scene.ramp(14, 15.4) : 1

                Arm { front: false }
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    // Bracing
                    ShapePath {
                        strokeColor: "#33455a"; strokeWidth: 1.5; fillColor: "transparent"
                        PathSvg { path: scene.bracing }
                    }
                    // Columns, floors, the crane on the top and the arm for the propellants on the right
                    ShapePath {
                        strokeColor: "transparent"; fillColor: "#1d2936"
                        PathSvg { path: "M0 0 H4.5 V176 H0 Z M16.5 0 H21 V176 H16.5 Z M-13 -1 H22 V3 H-13 Z M-13 8 H0 V10.5 H-13 Z M-13 0 H-11 V10 H-13 Z M0 21 H21 V23 H0 Z M0 64 H21 V66 H0 Z M0 108 H21 V110 H0 Z M0 152 H21 V154 H0 Z" }
                    }
                    ShapePath {
                        strokeColor: "#1d2936"; strokeWidth: 1.3; fillColor: "transparent"
                        PathSvg { path: "M-12 1 L-6 9 L0 1 M10 -1 V-15 M-6 9 V42 M21 104 H33 V116 L21 124 M21 104 L33 116 M21 116 H33" }
                    }
                    // Light edges, so that the columns stand out
                    ShapePath {
                        strokeColor: "#5f7a96"; strokeWidth: 0.7; fillColor: "transparent"
                        PathSvg { path: "M0.4 0 V176 M16.9 0 V176" }
                    }
                }
            }

            // Falcon 9 leans on a light frame that falls back at the liftoff
            Shape {
                visible: (scene.kind === "falcon" || scene.kind === "heavy") && !scene.landing
                x: scene.kind === "heavy" ? 64.6 : 59.2; y: parent.height - 142
                transform: Scale { origin.y: 132; xScale: 0.62; yScale: 0.57 }
                width: 14; height: 132
                preferredRendererType: Shape.CurveRenderer
                transformOrigin: Item.Bottom
                rotation: 1.5 + (scene.launching ? 9 * scene.ramp(5, 7) : 0)
                ShapePath {
                    strokeColor: "#45525f"; strokeWidth: 1.4; fillColor: "transparent"
                    PathSvg { path: "M2 12 L12 22 L2 34 L12 46 L2 58 L12 70 L2 82 L12 94 L2 106 L12 118 L2 132 M-1 14 H4 M-1 62 H4" }
                }
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#2c3742"
                    PathSvg { path: "M1 8 H3.5 V132 H1 Z M10.5 14 H13 V132 H10.5 Z M1 8 L13 14 V16 L1 10.5 Z" }
                }
            }

            Gantry {
                visible: scene.kind === "glenn" && !scene.landing
                x: 64.5; y: parent.height - tall - 9
                tall: 112
                arms: [[52, 5], [78, 5], [100, 5]]
            }
            Gantry {
                visible: scene.kind === "sls" && !scene.landing
                x: 71; y: parent.height - tall - 12
                tall: 126
                steel: "#59636d"
                arms: [[86, 10], [98, 12], [109, 12]]
            }
            // The pad of Electron is as small as the rocket
            Gantry {
                visible: scene.kind === "electron" && !scene.landing
                x: 58; y: parent.height - tall - 9
                transformOrigin: Item.BottomLeft
                scale: 0.3
                tall: 74
                arms: [[34, 4], [60, 4]]
            }
            Rectangle {
                visible: scene.kind === "electron" && !scene.landing
                x: 52; y: parent.height - 14; width: 8; height: 1.6; color: "#2b3947"
                Rectangle { x: 0.8; y: 1; width: 1.2; height: 5; color: "#2b3947" }
                Rectangle { x: 6; y: 1; width: 1.2; height: 5; color: "#2b3947" }
            }

            // Launch mount
            Rectangle {
                visible: scene.kind === "sls" && !scene.landing
                x: 34; y: parent.height - 14; width: 54; height: 6; color: "#59636d"
            }
            Rectangle {
                x: 42; y: parent.height - 14; width: 28; height: 4; color: "#2b3947"
                opacity: tower.opacity
                visible: !scene.landing && scene.kind !== "electron"
                Rectangle { x: 2; y: 4; width: 3; height: 10; color: "#2b3947" }
                Rectangle { x: 23; y: 4; width: 3; height: 10; color: "#2b3947" }
            }

            // Going up
            Item {
                visible: !scene.landing && (scene.blown === 0 || scene.failed)
                Repeater {
                    model: scene.sided ? [-1, 1] : []
                    Side { required property int modelData; direction: modelData }
                }
                First {
                    id: upBooster
                    readonly property real slowed: scene.apart > 0 ? partSpeed * Math.min(scene.apart, 3.4) ** 2 / 6.8 : 0
                    // Only some come back; the others tumble and fall
                    readonly property bool returns: scene.starship || scene.kind === "falcon"
                    x: 50
                    y: scene.tall - scene.climb - scene.spec.first + slowed
                    readonly property bool steered: returns || scene.kind === "glenn"
                    rotation: (steered ? -175 : -65) * scene.ramp(scene.partAt + 0.6, scene.partAt + 2.8)
                    twist: steered && scene.launching ? scene.twist(-175, scene.partAt + 0.6, scene.partAt + 2.8) : 0
                    opacity: 1 - scene.ramp(scene.partAt + 3, scene.partAt + 5)
                    flame: !scene.launching ? 0 : scene.t < scene.partAt ? scene.ramp(4, 5.2) * (0.8 + 0.4 * scene.ramp(5.5, 9))
                        : returns ? 0.55 * scene.ramp(scene.partAt + 2, scene.partAt + 2.6) * (1 - scene.ramp(scene.partAt + 3.6, scene.partAt + 4.6)) : 0
                }
                Upper {
                    visible: scene.blown < 0.12
                    x: 50
                    y: scene.tall - scene.climb - scene.spec.first - 0.9 * scene.acceleration * scene.apart * scene.apart - height
                    // Starship lights the engines before the stages part, the others after that
                    flame: !scene.launching ? 0 : 0.75 * (scene.starship ? scene.ramp(14.7, 15.3) : scene.ramp(scene.partAt + 0.4, scene.partAt + 1))
                }
                // The flash of the hot staging
                Rectangle {
                    readonly property real r: 8 + 26 * scene.ramp(14.8, 15.8)
                    x: 56 - r; y: upBooster.y - r
                    width: 2 * r; height: 2 * r; radius: r
                    color: "#ffcf90"
                    opacity: scene.launching && scene.starship ? 0.7 * scene.ramp(14.7, 14.9) * (1 - scene.ramp(15, 16)) : 0
                }
            }
            // The thick smoke of the solid boosters stays along the whole way
            Repeater {
                id: trail
                readonly property real step: (Math.min(scene.sideAt, scene.boom) - 5.5) / 56
                model: scene.kind === "sls" && scene.launching ? 56 : 0
                Rectangle {
                    required property int index
                    readonly property real since: 5.5 + trail.step * index
                    readonly property real age: scene.t - since
                    readonly property real gap: scene.climbAt(since + trail.step) - scene.climbAt(since)
                    readonly property real r: 6 + 9 * (1 - Math.exp(-Math.max(0, age) / 1.8))
                    x: 56 - r + 2.5 * Math.sin(index * 2.4) - 1.2 * Math.max(0, age)
                    y: scene.tall - scene.climbAt(since) + 16 - r
                    width: 2 * r; height: 2 * r + gap; radius: r
                    color: index % 3 ? "#ece8e2" : "#d3cec8"
                    opacity: age > 0 ? 0.42 * Math.min(1, age * 5) * (1 - scene.ramp(3, 8.5, age)) : 0
                    visible: opacity > 0
                }
            }
            Smoke { x: 56; y: parent.height; age: scene.launching ? scene.t - 4.2 : 0; scale: scene.kind === "sls" ? 1.7 : scene.kind === "heavy" ? 1.25 : scene.kind === "electron" ? 0.4 : 1 }

            // Rapid unscheduled disassembly: starts in the upper stage and takes the rest with it.
            // Falcon loses the fairing last, like Amos 6; Starship is gone at once, like Ship 36.
            Loader {
                active: scene.rud && scene.blown > 0
                width: parent.width; height: parent.height
                sourceComponent: scene.starship ? starshipShards : otherShards
            }
            Component {
                id: starshipShards
                Item {
                    Shard { y: scene.tall - 160; height: 25; age: scene.blown; across: -24; up: 52; spin: -120; Ship {} }
                    Shard { y: scene.tall - 135; height: 37; cut: 25; age: scene.blown - 0.2; across: 15; up: 12; spin: 55; Ship {} }
                    Shard { y: scene.tall - 98; height: 42; age: scene.blown - 0.5; across: -16; spin: -38; Booster {} }
                    Shard { y: scene.tall - 56; height: 42; cut: 42; age: scene.blown - 0.7; across: 6; spin: 20; Booster {} }
                }
            }
            Component {
                id: otherShards
                Item {
                    id: shards
                    readonly property real first: scene.spec.first
                    readonly property real nose: scene.spec.upper * 0.62
                    Shard { visible: scene.kind !== "sls"; y: scene.tall - 14 - shards.first - scene.spec.upper; height: shards.nose; age: scene.blown - 1.9; across: -7; spin: -30; Upper { } }
                    Shard { visible: scene.blown < 0.45; y: scene.tall - 14 - shards.first - scene.spec.upper + shards.nose; height: scene.spec.upper - shards.nose; cut: shards.nose; Upper { } }
                    Shard { y: scene.tall - 14 - shards.first; height: shards.first / 2; age: scene.blown - scene.spec.groundAt; across: -13; spin: -26; First { } }
                    Shard { y: scene.tall - 14 - shards.first / 2; height: shards.first / 2; cut: shards.first / 2; age: scene.blown - scene.spec.groundAt - 0.3; across: 5; spin: 14; First { } }
                    Shard { visible: scene.sided; x: 36 - 6.4; y: scene.tall - 78; height: 64; age: scene.blown - 0.5; across: -19; up: scene.kind === "sls" ? 34 : 4; spin: -34; Side { x: 0; y: 64 - height; direction: -1 } }
                    Shard { visible: scene.sided; x: 36 + 6.4; y: scene.tall - 78; height: 64; age: scene.blown - 0.6; across: 17; up: scene.kind === "sls" ? 40 : 6; spin: 40; Side { x: 0; y: 64 - height } }
                }
            }
            Escape { from: (scene.rud ? 14 : scene.blownAt) + scene.spec.first + 10.4; visible: scene.kind === "sls" && (scene.rud || scene.broken) && scene.blown > 0 && opacity > 0 }

            // Drone ship
            Shape {
                visible: scene.onDrone
                x: 4; y: parent.height - 27
                // Jacklyn of Blue Origin is longer
                transform: Scale { origin.x: 52; xScale: scene.kind === "glenn" ? 1.22 : 1 }
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#2a323a"
                    PathSvg { path: "M0 3 H104 L98 22 H6 Z M1 -5 H11 V3 H1 Z M93 -5 H103 V3 H93 Z" }
                }
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#7d8791"
                    PathSvg { path: "M0 2.5 H104 V4.5 H0 Z" }
                }
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#e8ecef"
                    PathSvg { path: "M36 2.5 H68 V4.5 H36 Z" }
                }
            }
            // Landing zone; two for the side boosters
            Repeater {
                model: !scene.onLand ? [] : scene.twins ? [-25, 25] : [0]
                Rectangle {
                    required property real modelData
                    x: 56 + modelData - width / 2; y: parent.height - 11
                    width: scene.twins ? 40 : 70; height: 4; radius: 1
                    color: "#8a9097"
                    Rectangle { x: parent.width / 2 - 10; width: 20; height: 2; color: "#eef1f3" }
                }
            }

            // Coming down
            Lander { id: down; shift: scene.twins ? -25 : 0 }
            Loader {
                active: scene.twins
                width: parent.width; height: parent.height
                sourceComponent: Item { Lander { shift: 25; from: 1; late: 0.7 } }
            }
            Loader {
                id: recovery
                // In the middle; there is no tower next to it
                x: 72; y: parent.height - 15
                active: scene.recovering
                sourceComponent: Recovery { act: scene.act; t: scene.t; from: scene.tall + 10; edge: scene.wide / 2 }
            }

            Arm {
                x: tower.x
                y: tower.y + 44
                visible: tower.visible
            }

            Debris {
                model: scene.boom < Infinity ? 16 : 0
                age: scene.blown
                force: (scene.rud ? 1 : 0.7) * (scene.kind === "electron" ? 0.45 : 1)
                from: Qt.point(56, scene.tall - (scene.launching ? scene.blownAt + 40 : scene.rud ? (scene.starship ? 112 : 20 + scene.spec.first) : scene.starship ? 44 : 38))
                floor: scene.tall - (scene.rud ? 9 : 12)
            }
            Blast {
                visible: !scene.launching && age > 0
                readonly property real floor: scene.rud ? 8 : scene.onDrone ? 23 : 11
                readonly property real half: scene.starship ? 38 : 0.6 * scene.spec.first
                readonly property real tilt: down.rotation * Math.PI / 180
                x: -stage.x
                y: scene.tall - floor - height
                width: scene.wide
                height: 300
                age: scene.blown
                groundAt: scene.rud ? scene.spec.groundAt : 0.2
                power: scene.rud ? scene.spec.power : scene.isShip || scene.kind === "glenn" ? 0.62 : scene.starship ? 0.68 : 0.5
                base: Qt.point(-16, 8)
                tip: scene.rud ? Qt.point(-16, scene.starship ? 128 : scene.spec.first + scene.spec.upper * 0.2)
                    : Qt.point(-16 + half * Math.sin(tilt), 8 + half * Math.cos(tilt))
            }
            // The same in the air; what is left of the speed carries it on for a while
            Blast {
                visible: scene.launching && age > 0
                x: -stage.x
                y: scene.tall - scene.blownAt - 50 * (1 - Math.exp(-age)) + under - height
                width: scene.wide
                height: 320 + under
                // Room for the glow below
                readonly property real under: 160
                age: scene.launching ? scene.blown : 0
                groundAt: 1000
                power: scene.spec.power * (scene.broken ? 0.95 : 0.68)
                base: Qt.point(-16, under)
                tip: Qt.point(-16, under + (scene.broken ? scene.spec.first + 0.5 * scene.spec.upper : 0.85 * scene.spec.upper))
            }

            // The sea
            Item {
                anchors.bottom: parent.bottom
                x: -stage.x
                width: scene.wide
                height: 16
                visible: scene.landing && !scene.caught && !scene.onLand
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#e05583a6" }
                        GradientStop { position: 1; color: "#ff274a6b" }
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    visible: scene.blown > 0
                    opacity: 0.6 * scene.ramp(scene.boom, scene.boom + 0.2) * (1 - scene.ramp(scene.boom + 1.5, scene.boom + 6))
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#80602010" }
                        GradientStop { position: 0.4; color: "#ffb060" }
                        GradientStop { position: 1; color: "#80602010" }
                    }
                }
                Repeater {
                    model: Math.ceil(scene.wide / 28) + 1
                    Rectangle {
                        required property int index
                        x: index * 28 - 12 + 6 * Math.sin(scene.t * 1.6 + index)
                        y: -2 + 1.5 * Math.sin(scene.t * 2.1 + index * 2)
                        width: 22; height: 4; radius: 2
                        color: "#8fc0e6"
                    }
                }
                // Drops
                Repeater {
                    model: scene.act.endsWith("Splash") || scene.act.endsWith("Drop") ? 18 : 0
                    Rectangle {
                        required property int index
                        readonly property real age: Math.max(0, scene.t - (recovery.item?.splashAt ?? 18))
                        readonly property real turn: Math.abs(Math.sin(index * 12.9898) * 43758.5453 % 1)
                        readonly property real small: scene.recovering ? 0.5 : 1
                        x: stage.x + (scene.recovering ? 72 : 30) + ((index - 8.5) * (3 + 6 * turn) * age + 20 * (turn - 0.5)) * small
                        y: -(40 + 40 * turn) * small * age + 38 * age * age
                        width: (2 + 2 * turn) * small; height: width; radius: width / 2
                        color: "#cfe6f8"
                        visible: age > 0 && y < 4
                    }
                }
            }
        }
    }
}
