/*
 * Starship and Falcon 9 animations. Everything is a function of the time t, so any moment can be drawn.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: scene

    // "starship" or "falcon" followed by "Launch", "Rud" (explosion on the pad), "Break" (on the way
    // up) or "Fail" (the upper stage after the separation),
    // "booster" or "ship" followed by "Catch", "Splash" or "Loss",
    // "falcon" followed by "Drone" (drone ship), "Land", "Splash" or "Loss"
    property string act: "starshipLaunch"
    // Seconds from the start of the animation
    property real t: 0
    readonly property real duration: act.endsWith("Launch") || broken ? 21 : failed ? 25 : act.endsWith("Rud") ? 17 : act === "falconLoss" ? 26 : 24
    // In a horizontal panel the rocket flies to the right, or to the left when mirrored
    property bool vertical: true
    property bool mirrored: false
    property real size: 1

    readonly property bool broken: act.endsWith("Break")
    readonly property bool failed: act.endsWith("Fail")
    readonly property bool launching: (act.endsWith("Launch") || broken || failed) && !standing
    // Only stands on the pad and waits
    property bool standing: false
    property bool falconStands: false
    readonly property bool falcon: standing ? falconStands : act.startsWith("falcon")
    readonly property bool rud: act.endsWith("Rud") && !standing
    readonly property bool onDrone: landing && (act === "falconDrone" || act === "falconLoss")
    readonly property bool onLand: landing && act === "falconLand"
    readonly property bool isShip: act.startsWith("ship")
    readonly property bool caught: act.endsWith("Catch")
    readonly property bool lost: act.endsWith("Loss")
    readonly property bool landing: !launching && !standing && !rud

    // When it blows up. A lost Falcon first falls over on the deck.
    readonly property real boom: standing ? Infinity : rud ? 4 : broken ? 12 : failed ? 16.6 : act === "falconLoss" ? 16.9 : lost ? 15 : Infinity
    readonly property real blown: Math.max(0, t - boom)
    readonly property real toppled: act === "falconLoss" ? 54 * Math.max(0, Math.min(1.1, (t - 14.9) / 2)) ** 2 : 0

    // The scene is drawn upright, 120 units wide, and then scaled and turned
    // A thin panel is filled, a thick one only partly.
    readonly property real thickness: vertical ? width : height
    readonly property real fullUnit: Math.max(0.1, Math.min(thickness / 116, Math.max(thickness * 0.58, Math.min(thickness, 56)) / 120 * size))
    // Smaller when there is not enough room along the panel
    property real limit: Infinity
    readonly property real unit: Math.max(0.1, Math.min(fullUnit, limit / 205))
    readonly property real wide: thickness / unit
    // The room that the tower needs along the panel
    readonly property real room: 205 * unit
    readonly property real fullRoom: 205 * fullUnit
    readonly property real tall: (vertical ? height : width) / unit

    // 0 before a, 1 after b, smooth between
    function ramp(a, b) {
        const x = Math.max(0, Math.min(1, (t - a) / (b - a)));
        return x * x * (3 - 2 * x);
    }

    // Flight up: ignition at 4 s, liftoff at 5.5 s, stages part at 15 s at 60 % of the height
    readonly property real partHeight: tall * 0.6
    readonly property real acceleration: 2 * partHeight / (9.5 * 9.5)
    readonly property real partSpeed: acceleration * 9.5
    readonly property real rise: Math.max(0, t - 5.5)
    readonly property real apart: Math.max(0, t - 15)
    // Where the engines of the exploding part are at that moment
    readonly property real blownAt: broken ? 14 + acceleration * 6.5 * 6.5 / 2 : 14 + partHeight + partSpeed * 1.6 + boosterLength + 0.9 * acceleration * 1.6 * 1.6
    readonly property real climb: launching ? 14 + (apart > 0 ? partHeight + partSpeed * apart : acceleration * rise * rise / 2) : 14

    // Flight down: from 2 s it falls at a steady speed, held back by the air. The engines start as
    // late as 11.5 s and stop it at 15 s; the height where that happens makes the speeds meet.
    readonly property real brakeAt: 11.5
    readonly property real target: caught ? (isShip ? 96 : 60) : onDrone ? 33 : onLand ? 19 : 6
    readonly property real boosterLength: falcon ? 92 : 84
    readonly property real drop: tall + 30 - target
    readonly property real brakeHeight: drop * (15 - brakeAt) / (2 * (brakeAt - 2) + 15 - brakeAt)
    readonly property real sink: t < brakeAt
        ? target + drop - (drop - brakeHeight) * Math.max(0, t - 2) / (brakeAt - 2)
        : target + brakeHeight * Math.pow(1 - Math.min(1, (t - brakeAt) / (15 - brakeAt)), 2)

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
        property real power: 0
        visible: power > 0
        width: 12
        height: 46 * power * (0.88 + 0.12 * Math.sin(scene.t * 71) * Math.sin(scene.t * 47))
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 13; height: parent.height; radius: 6
            gradient: Gradient {
                GradientStop { position: 0; color: "#ffd9a0" }
                GradientStop { position: 0.35; color: "#e0ff9a4a" }
                GradientStop { position: 1; color: "#00c050a0" }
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
        width: 12
        height: 62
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

    // First stage of Falcon 9, with the black interstage and legs. In its own scale: 48 m = 92 units.
    component FalconBooster: Item {
        id: first
        property alias flame: firstFlame.power
        // 0 = legs folded, 1 = legs out
        property real legs: 0
        property bool used: false
        width: 8
        height: 92
        Flame { id: firstFlame; scale: 0.8; transformOrigin: Item.Top; anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
        Rectangle {
            width: 8; height: 92; antialiasing: true
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#a9b0b8" }
                GradientStop { position: 0.4; color: "#ffffff" }
                GradientStop { position: 1; color: "#a2a9b2" }
            }
        }
        // Soot of the flight down
        Rectangle {
            visible: first.used
            y: 40; width: 8; height: 52; antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0; color: "#00302c28" }
                GradientStop { position: 0.4; color: "#80302c28" }
                GradientStop { position: 1; color: "#b0302c28" }
            }
        }
        Rectangle { width: 8; height: 15; color: "#23282e"; antialiasing: true }
        Rectangle { x: -5; y: 11; width: 5; height: 4; color: "#3a4149"; visible: first.used; antialiasing: true }
        Rectangle { x: 8; y: 11; width: 5; height: 4; color: "#3a4149"; visible: first.used; antialiasing: true }
        Rectangle { y: 89; width: 8; height: 3; color: "#23282e"; antialiasing: true }
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                x: modelData < 0 ? -1.2 : 6.2
                y: 69; width: 3; height: 21; radius: 1
                color: "#23282e"
                antialiasing: true
                transformOrigin: Item.Bottom
                rotation: modelData * 115 * first.legs
            }
        }
    }

    // Second stage with the fairing
    component FalconUpper: Item {
        property alias flame: upperFlame.power
        width: 8
        height: 58
        Flame { id: upperFlame; scale: 0.7; transformOrigin: Item.Top; anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: -1.5; x2: 9.5
                    GradientStop { position: 0; color: "#a9b0b8" }
                    GradientStop { position: 0.4; color: "#ffffff" }
                    GradientStop { position: 1; color: "#a2a9b2" }
                }
                PathSvg { path: "M0 58 V33 L-1.8 29 V13 C-1.8 6 1.5 1 4 0 C6.5 1 9.8 6 9.8 13 V29 L8 33 V58 Z" }
            }
            ShapePath {
                strokeColor: "#8b939c"; strokeWidth: 0.7; fillColor: "transparent"
                PathSvg { path: "M-1.8 29 H9.8 M0 33 H8" }
            }
        }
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
            height: 215
            Rectangle {
                width: parent.width; height: parent.height - 84
                gradient: Gradient {
                    GradientStop { position: 0; color: "#006f8fb4" }
                    GradientStop { position: 0.3; color: "#d07f9cbd" }
                    GradientStop { position: 0.75; color: "#f0d3cdc6" }
                    GradientStop { position: 1; color: "#f6f3d3ae" }
                }
            }
            Rectangle {
                y: parent.height - 84; width: parent.width; height: 84
                gradient: Gradient {
                    GradientStop { position: 0; color: "#9db4c6" }
                    GradientStop { position: 0.2; color: "#6d92b1" }
                    GradientStop { position: 1; color: "#35597c" }
                }
            }
            // Glints on the water
            Repeater {
                model: 26
                Rectangle {
                    required property int index
                    readonly property real depth: (index * 0.381966) % 1
                    x: (index * 61.8) % scene.wide - width / 2
                    y: parent.height - 80 + 68 * depth
                    width: 5 + 11 * depth; height: 0.8 + 0.7 * depth
                    color: "#d9e6ef"
                    opacity: 0.38
                }
            }
            // The beach
            Rectangle {
                visible: !scene.landing || scene.caught || scene.onLand
                y: parent.height - 9; width: parent.width; height: 9
                gradient: Gradient {
                    GradientStop { position: 0; color: "#a59a83" }
                    GradientStop { position: 1; color: "#6e6553" }
                }
            }
            // Next to the fire everything else looks dark
            Rectangle {
                anchors.fill: parent
                visible: scene.blown > 0 && !scene.launching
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
                visible: !scene.falcon && (!scene.landing || scene.caught)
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
                visible: scene.falcon && !scene.landing
                x: 62; y: parent.height - 142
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

            // Launch mount
            Rectangle {
                x: 42; y: parent.height - 14; width: 28; height: 4; color: "#2b3947"
                opacity: tower.opacity
                visible: !scene.landing
                Rectangle { x: 2; y: 4; width: 3; height: 10; color: "#2b3947" }
                Rectangle { x: 23; y: 4; width: 3; height: 10; color: "#2b3947" }
            }

            // Going up
            Item {
                visible: !scene.landing && (scene.blown === 0 || scene.failed)
                Item {
                    id: upBooster
                    property real flame
                    width: 12
                    height: scene.boosterLength
                    Booster { visible: !scene.falcon; flame: parent.flame }
                    FalconBooster { visible: scene.falcon; x: 2; flame: parent.flame }
                    readonly property real slowed: scene.apart > 0 ? partSpeed * Math.min(scene.apart, 3.4) ** 2 / 6.8 : 0
                    x: 50
                    y: scene.tall - scene.climb - scene.boosterLength + slowed
                    rotation: -175 * scene.ramp(15.6, 17.8)
                    opacity: 1 - scene.ramp(18, 20)
                    flame: !scene.launching ? 0 : scene.t < 15 ? scene.ramp(4, 5.2) * (0.8 + 0.4 * scene.ramp(5.5, 9)) : 0.55 * scene.ramp(17, 17.6) * (1 - scene.ramp(18.6, 19.6))
                }
                Item {
                    visible: scene.blown < 0.12
                    x: 50
                    y: scene.tall - scene.climb - scene.boosterLength - 0.9 * scene.acceleration * scene.apart * scene.apart
                    Ship { y: -height; visible: !scene.falcon; flame: scene.launching ? 0.75 * scene.ramp(14.7, 15.3) : 0 }
                    // Falcon lights the second stage only after the stages part
                    FalconUpper { x: 2; y: -height; visible: scene.falcon; flame: scene.launching ? 0.75 * scene.ramp(15.4, 16) : 0 }
                }
                // The flash of the hot staging
                Rectangle {
                    readonly property real r: 8 + 26 * scene.ramp(14.8, 15.8)
                    x: 56 - r; y: upBooster.y - r
                    width: 2 * r; height: 2 * r; radius: r
                    color: "#ffcf90"
                    opacity: scene.launching && !scene.falcon ? 0.7 * scene.ramp(14.7, 14.9) * (1 - scene.ramp(15, 16)) : 0
                }
            }
            Smoke { x: 56; y: parent.height; age: scene.launching ? scene.t - 4.2 : 0 }

            // Rapid unscheduled disassembly: starts in the upper stage and takes the rest with it.
            // Falcon loses the fairing last, like Amos 6; Starship is gone at once, like Ship 36.
            Shard { visible: scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 164; height: 32; age: scene.blown - 2.1; across: -7; spin: -30; FalconUpper { x: 2 } }
            Shard { visible: scene.falcon && scene.rud && scene.blown > 0 && scene.blown < 0.45; y: scene.tall - 132; height: 26; cut: 32; FalconUpper { x: 2 } }
            Shard { visible: scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 106; height: 46; age: scene.blown - 1.1; across: -13; spin: -26; FalconBooster { x: 2 } }
            Shard { visible: scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 60; height: 46; cut: 46; age: scene.blown - 1.4; across: 5; spin: 14; FalconBooster { x: 2 } }
            Shard { visible: !scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 160; height: 25; age: scene.blown; across: -24; up: 52; spin: -120; Ship {} }
            Shard { visible: !scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 135; height: 37; cut: 25; age: scene.blown - 0.2; across: 15; up: 12; spin: 55; Ship {} }
            Shard { visible: !scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 98; height: 42; age: scene.blown - 0.5; across: -16; spin: -38; Booster {} }
            Shard { visible: !scene.falcon && scene.rud && scene.blown > 0; y: scene.tall - 56; height: 42; cut: 42; age: scene.blown - 0.7; across: 6; spin: 20; Booster {} }

            // Drone ship
            Shape {
                visible: scene.onDrone
                x: 4; y: parent.height - 27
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
            // Landing zone
            Rectangle {
                visible: scene.onLand
                x: 8; y: parent.height - 11; width: 96; height: 4; radius: 1
                color: "#8a9097"
                Rectangle { x: 32; width: 32; height: 2; color: "#eef1f3" }
            }

            // Coming down
            Item {
                id: down
                visible: scene.landing
                readonly property real length: scene.isShip ? 62 : scene.boosterLength
                // Comes from the side and slides to its place at the end. The boosters lean on the air
                // and glide on it.
                x: 50 - (scene.falcon ? 14 : 24) * (1 - scene.ramp(12.2, 14.4)) - (scene.isShip ? 0 : 12 * (1 - Math.min(1, scene.t / 12)))
                y: scene.tall - scene.sink - length
                width: 12
                height: length
                transformOrigin: Item.Bottom
                rotation: (scene.isShip ? 0 : ((scene.falcon ? -9 : -20) + 2 * Math.sin(scene.t * 1.7)) * (1 - scene.ramp(11.8, 13)))
                    + 5 * scene.ramp(12.4, 13.1) * (1 - scene.ramp(13.2, 14.4))
                    - (scene.lost ? scene.toppled : scene.caught || scene.onLand || scene.onDrone ? 0 : 84 * scene.ramp(16, 18.6))
                opacity: scene.lost ? 1 - scene.ramp(scene.boom, scene.boom + 0.25) : scene.caught || scene.onLand || scene.onDrone ? 1 : 1 - scene.ramp(18.4, 20.4)
                // A lost one has no landing burn worth the name
                readonly property real burn: scene.ramp(11.1, 11.6) * (1 - scene.ramp(15.4, 15.9)) * (scene.lost ? 0.3 : 1.1 - 0.4 * scene.ramp(12.6, 13.6))

                Booster { visible: !scene.isShip && !scene.falcon; flame: down.burn }
                FalconBooster {
                    x: 2
                    visible: scene.falcon
                    used: true
                    legs: scene.ramp(12.9, 14.2)
                    // Falcon also brakes with the engines high above, before the thick air
                    flame: down.burn * 0.8 + 0.6 * scene.ramp(3.4, 3.8) * (1 - scene.ramp(5.2, 5.6))
                }
                Ship {
                    visible: scene.isShip
                    // Falls on its belly to brake in the air; the engines swing it upright at the last moment
                    rotation: (3 * Math.sin(scene.t * 1.9) - 86) * (1 - (scene.lost ? 0.6 : 1) * scene.ramp(11.2, 12.7))
                    heat: 1 - scene.ramp(4.5, 7.5)
                    flame: down.burn
                }
            }

            Arm {
                x: tower.x
                y: tower.y + 44
                visible: tower.visible
            }

            Debris {
                model: scene.boom < Infinity ? 16 : 0
                age: scene.blown
                force: scene.rud ? 1 : 0.7
                from: Qt.point(56, scene.tall - (scene.launching ? scene.blownAt + 40 : scene.rud ? 112 : 44))
                floor: scene.tall - (scene.rud ? 9 : 12)
            }
            Blast {
                visible: !scene.launching && age > 0
                readonly property real floor: scene.rud ? 8 : scene.onDrone ? 23 : 11
                readonly property real tilt: down.rotation * Math.PI / 180
                x: -stage.x
                y: scene.tall - floor - height
                width: scene.wide
                height: 300
                age: scene.blown
                groundAt: scene.act === "falconRud" ? 1.3 : scene.rud ? 0.55 : 0.2
                power: scene.rud ? (scene.falcon ? 0.9 : 1.1) : scene.isShip ? 0.62 : 0.68
                base: Qt.point(-16, 8)
                tip: scene.rud ? Qt.point(-16, scene.falcon ? 108 : 128)
                    : Qt.point(-16 + 38 * Math.sin(tilt), 8 + 38 * Math.cos(tilt))
            }
            // The same in the air; what is left of the speed carries it on for a while
            Blast {
                visible: scene.launching && age > 0
                x: -stage.x
                y: scene.tall - scene.blownAt - 50 * (1 - Math.exp(-age)) + 60 - height
                width: scene.wide
                height: 380
                age: scene.launching ? scene.blown : 0
                groundAt: 1000
                power: scene.broken ? 1.05 : 0.75
                base: Qt.point(-16, 60)
                tip: Qt.point(-16, scene.broken ? 178 : 112)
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
                    model: scene.act.endsWith("Splash") ? 18 : 0
                    Rectangle {
                        required property int index
                        readonly property real age: Math.max(0, scene.t - 18)
                        readonly property real turn: Math.abs(Math.sin(index * 12.9898) * 43758.5453 % 1)
                        x: stage.x + 30 + (index - 8.5) * (3 + 6 * turn) * age + 20 * (turn - 0.5)
                        y: -(40 + 40 * turn) * age + 38 * age * age
                        width: 2 + 2 * turn; height: width; radius: width / 2
                        color: "#cfe6f8"
                        visible: age > 0 && y < 4
                    }
                }
            }
        }
    }
}
