/*
 * The whole flight of a Falcon 9 over the desktop, with a camera that follows the first stage.
 * Everything is a function of the time t, so any moment can be drawn. The way is in course.js.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes
import "course.js" as Course

Item {
    id: all

    // Where the first stage lands
    property bool toShip: false
    // "down" = it lands, "lost" = the scene ends before the crash, "none" = it does not try to land
    property string ending: "down"
    // Seconds from the start of the animation
    property real t: 0
    property real size: 1
    // What a panel covers at the bottom of the screen
    property real covered: 0

    // Drawn in a scene that is about 1200 units high, and scaled to the screen
    readonly property real unit: Math.max(0.1, Math.min(height / 1200 * size, width / 1300))
    readonly property real wide: width / unit
    readonly property real tall: height / unit
    readonly property var course: Course.plan(toShip, wide, tall - covered / unit)
    readonly property real duration: ending === "down" ? course.touch + 8 : ending === "lost" ? course.brake + 2.4 : Course.PARTING + 9

    readonly property var camera: course.camera(t)
    readonly property real ground: tall - 46 - covered / unit
    // It appears on the wallpaper and fades away again
    readonly property real shown: ramp(0, 1.6) * (1 - ramp(duration - 2, duration))

    clip: true

    function ramp(a, b) {
        return Course.ramp(a, b, t);
    }

    component Glow: Shape {
        id: glow
        property color tint: "#ffb060"
        property real reach: 100
        width: 2 * reach
        height: 2 * reach
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: glow.reach; centerY: glow.reach
                focalX: glow.reach; focalY: glow.reach
                centerRadius: Math.max(1, glow.reach)
                GradientStop { position: 0; color: glow.tint }
                GradientStop { position: 0.25; color: Qt.alpha(glow.tint, glow.tint.a * 0.42) }
                GradientStop { position: 0.55; color: Qt.alpha(glow.tint, glow.tint.a * 0.1) }
                GradientStop { position: 1; color: Qt.alpha(glow.tint, 0) }
            }
            PathRectangle { width: 2 * glow.reach; height: 2 * glow.reach }
        }
    }

    // A piece of smoke or cloud, lit = 1 in the light of the engines
    component Puff: Item {
        id: puff
        property real r: 1
        property real lit: 0
        width: 2 * r
        height: 2 * r
        Image { anchors.fill: parent; source: "../images/puff-grey.png"; opacity: 1 - puff.lit; visible: opacity > 0.01 }
        Image { anchors.fill: parent; source: "../images/puff-warm.png"; opacity: puff.lit; visible: opacity > 0.01 }
    }

    // Narrow and bright in thick air, wide and pale high up
    component Plume: Item {
        id: plume
        property real power: 0
        property real thin: 0
        property real wide: 5
        // The ground stops it
        property real most: 1e6
        readonly property real flicker: 0.93 + 0.07 * Math.sin(all.t * 71) * Math.sin(all.t * 47)
        readonly property real reach: Math.min(most, power * flicker * (44 + 26 * thin))
        visible: power > 0.01
        Shape {
            preferredRendererType: Shape.CurveRenderer
            opacity: 0.75 - 0.35 * plume.thin
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    y1: 0; y2: Math.max(1, plume.reach)
                    GradientStop { position: 0; color: "#ffe2b0" }
                    GradientStop { position: 0.3; color: "#e0ff9a4a" }
                    GradientStop { position: 1; color: "#00d06030" }
                }
                PathSvg {
                    readonly property real w: plume.wide / 2
                    readonly property real b: w * (1.1 + 3.4 * plume.thin)
                    readonly property real l: plume.reach
                    path: `M${-w} 0 C${-b} ${l * 0.25} ${-b} ${l * 0.6} ${-b * 0.35} ${l} H${b * 0.35} C${b} ${l * 0.6} ${b} ${l * 0.25} ${w} 0 Z`
                }
            }
        }
        Rectangle {
            x: -plume.wide * 0.32
            width: plume.wide * 0.64; height: plume.reach * 0.5; radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: "#ffffff" }
                GradientStop { position: 1; color: "#00ffe8c8" }
            }
        }
    }

    // A lattice tower against lightning
    component Mast: Item {
        id: mast
        property real tall: 300
        property color steel
        readonly property string web: {
            const half = k => 9 - 7 * k / 17;
            const y = k => -mast.tall * 0.9 * k / 17;
            let path = "";
            for (let k = 0; k < 17; ++k) {
                path += `M${-half(k)} ${y(k)} L${half(k + 1)} ${y(k + 1)} M${half(k)} ${y(k)} L${-half(k + 1)} ${y(k + 1)} M${-half(k)} ${y(k)} H${half(k)} `;
            }
            return path;
        }
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Qt.darker(mast.steel, 1.25); strokeWidth: 1; fillColor: "transparent"; PathSvg { path: mast.web } }
            ShapePath {
                strokeColor: mast.steel; strokeWidth: 1.8; fillColor: "transparent"
                PathSvg { path: `M-9 0 L-2 ${-mast.tall * 0.9} V${-mast.tall * 0.92} H2 V${-mast.tall * 0.9} L9 0 M0 ${-mast.tall * 0.92} V${-mast.tall}` }
            }
        }
        Rectangle {
            x: -2; y: -mast.tall * 0.93 - 2
            width: 4; height: 4; radius: 2
            color: "#ff5040"
            opacity: 0.35 + 0.65 * Math.max(0, Math.sin(all.t * 2.6))
        }
    }

    // A thin cloud. The nearer ones move faster.
    component Bank: Repeater {
        id: bank
        property real across
        property real up
        property real near: 1
        property real strength: 0.16
        model: 12
        Puff {
            required property int index
            readonly property real u: (index * 0.618 + bank.up * 0.0137) % 1
            readonly property real v: (index * 0.754 + bank.up * 0.0071) % 1
            r: 90 + 110 * v
            transform: Scale { origin.y: r; yScale: 0.22 }
            x: bank.across - all.camera.x * bank.near + 900 * (u - 0.5) + 3 * all.t - r
            y: all.ground + (all.camera.y - bank.up) * bank.near + 46 * (v - 0.5) - r
            lit: 0.6 * world.burn * Math.exp(-Math.hypot(x + r - world.engineX + all.camera.x, y + r - world.engineY - all.camera.y) / 210)
            opacity: bank.strength
            visible: y < all.tall && y > -2 * r && x > -2 * r && x < all.wide
        }
    }

    Item {
        id: picture
        width: all.wide
        height: all.tall
        scale: all.unit
        transformOrigin: Item.TopLeft
        opacity: all.shown

        // Stars come out above the clouds; far away, so they hardly move
        Repeater {
            model: 150
            Rectangle {
                required property int index
                readonly property real far: 0.03 + 0.05 * ((index * 0.37) % 1)
                readonly property real span: all.wide + 180
                x: ((index * 0.618034 % 1 * span - all.camera.x * far) % span + span) % span - 90
                y: (index * 0.754878 % 1 * (all.tall + 100) + all.camera.y * far) % (all.tall + 100) - 50
                width: index % 6 ? 1.6 : 2.6
                height: width
                radius: width / 2
                color: "white"
                opacity: (0.25 + 0.55 * (index * 0.43 % 1)) * Course.ramp(900, 2600, all.camera.y) * (1 - Course.ramp(0.32, 0.63, y / all.tall))
                visible: opacity > 0.01
            }
        }

        Bank { across: all.course.pad - 300; up: 1500; near: 0.6; strength: 0.1 }
        Bank { across: all.course.pad + 900; up: 2100; near: 0.6; strength: 0.1 }
        Bank { across: all.course.pad + 450; up: 950 }
        Bank { across: all.course.pad - 500; up: 1250 }
        Bank { across: all.course.pad + 1100; up: 1700; strength: 0.12 }
        // Over the sea far away
        Bank { model: all.toShip ? 12 : 0; across: all.course.zone * 0.55 - 100; up: 2250; near: 0.55; strength: 0.1 }
        Bank { model: all.toShip ? 12 : 0; across: all.course.zone - 1100; up: 2000; strength: 0.13 }
        Bank { model: all.toShip ? 12 : 0; across: all.course.zone - 350; up: 1500 }
        Bank { model: all.toShip ? 12 : 0; across: all.course.zone - 900; up: 1050 }
        Bank { model: all.toShip ? 12 : 0; across: all.course.zone + 350; up: 900 }

        // Everything that the camera leaves behind
        Item {
            id: world
            width: parent.width
            height: parent.height
            x: -all.camera.x
            y: all.camera.y

            // Pixels of the scene for one unit of Parts.qml; half of the first stage
            readonly property real grain: 2.6
            readonly property real half: 28.25 * grain
            readonly property var one: all.course.first(all.t)
            readonly property var two: all.course.second(all.t)
            readonly property bool parted: all.t >= Course.PARTING
            readonly property real legs: all.ramp(all.course.touch - 1.9, all.course.touch - 0.5)
            readonly property real oneY: all.ground - 12 * (1 - all.ramp(Course.LIFTOFF, 12)) - half - one.h - 1 - 3.6 * grain * legs
            readonly property real twoY: all.ground - 1 - half - two.h
            // It gets smaller on its way to the orbit
            readonly property real twoGrain: grain * (1 - 0.35 * Course.ramp(2, 9, two.age))
            readonly property real twoBurn: all.ramp(Course.PARTING + 1.1, Course.PARTING + 1.7)

            // The burns: up, back to the land, before the thick air, and the landing
            readonly property real up: all.ramp(3.6, 5) * (1 - all.ramp(Course.CUTOFF - 0.15, Course.CUTOFF))
            readonly property real back: all.toShip ? 0 : all.ramp(all.course.turned, all.course.turned + 0.5) * (1 - all.ramp(all.course.turnedEnd - 0.2, all.course.turnedEnd))
            readonly property real slow: all.ramp(all.course.entry, all.course.entry + 0.3) * (1 - all.ramp(all.course.entry + 2.4, all.course.entry + 2.6))
            // A lost one has no landing burn
            readonly property real land: all.ending !== "down" ? 0 : all.ramp(all.course.brake - 0.2, all.course.brake + 0.3) * (1 - all.ramp(all.course.touch - 0.05, all.course.touch + 0.25))
            readonly property real burn: Math.max(up, 0.6 * back, 0.75 * slow, 0.72 * land)
            readonly property real engineX: one.x - Math.sin(one.turn * Course.RAD) * half
            readonly property real engineY: oneY + Math.cos(one.turn * Course.RAD) * half

            function seen(x, y, r) {
                return x + r > all.camera.x && x - r < all.camera.x + all.wide && y + r > -all.camera.y && y - r < all.tall - all.camera.y;
            }

            // Smoke along the way up; the wind pulls it apart
            Repeater {
                model: all.course.trail.length
                Puff {
                    required property int index
                    readonly property real born: all.course.trail[index] + 0.03
                    readonly property real age: all.t - born
                    readonly property var from: all.course.first(born)
                    readonly property real u: 2 * ((index * 0.7548776662) % 1) - 1
                    readonly property real turn: from.turn * Course.RAD
                    r: world.grain * (4 + 9 * (1 - Math.exp(-age / 3.5)) + 0.45 * age) * (1 + 0.2 * u)
                    x: from.x - Math.sin(turn) * world.half + age * (5 * Math.sin(from.h / 240) + 1.5 * u) - r
                    y: all.ground - world.half - from.h + Math.cos(turn) * world.half + 6 * world.grain - r
                    lit: Math.exp(-age * 1.6)
                    opacity: age <= 0 ? 0 : (0.17 + 0.14 * lit) * 1.5 * Math.exp(-age / 15) * Math.min(1, age * 5) * (1 - 0.75 * Course.ramp(1000, 2700, from.h))
                    visible: age > 0 && opacity > 0.004 && world.seen(x + r, y + r, r)
                }
            }

            // Light over the ground
            Glow {
                reach: 520
                tint: "#c0ff9a50"
                x: world.engineX - reach; y: all.ground - reach + 20
                opacity: world.burn * Math.exp(-world.one.h / 170)
                visible: opacity > 0.01
                transform: Scale { origin.y: 520; yScale: 0.32 }
            }

            // The sea begins behind the pad. Only the part in the picture is drawn.
            Item {
                id: sea
                readonly property real coast: all.course.pad + 700
                visible: all.toShip && width > 0
                x: Math.max(coast, all.camera.x - 40)
                y: all.ground + 3
                width: all.camera.x + all.wide + 40 - x
                height: all.tall - all.ground
                clip: true
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#3a2836" }
                        GradientStop { position: 1; color: "#120a12" }
                    }
                }
                Repeater {
                    model: all.toShip ? 90 : 0
                    Rectangle {
                        required property int index
                        readonly property real depth: (index * 0.381966) % 1
                        readonly property real span: all.wide + 280
                        readonly property real across: ((index * 0.618034 % 1 * span - all.camera.x) % span + span) % span - 100
                        readonly property real lit: world.burn * Math.exp(-world.one.h / 200) * Math.exp(-Math.abs(all.camera.x + across - world.engineX) / 170)
                        x: all.camera.x + across - sea.x + 5 * Math.sin(all.t * 0.7 + index)
                        y: 3 + 38 * depth
                        width: 14 + 30 * depth; height: 1 + depth; radius: 1
                        color: Qt.rgba(0.78 + 0.22 * lit, 0.62 + 0.1 * lit, 0.68 - 0.25 * lit, 1)
                        opacity: 0.16 + 0.1 * Math.sin(all.t * 1.3 + index * 2) + 0.6 * lit
                    }
                }
            }
            // The land, with a beach when there is the sea
            Shape {
                y: all.ground
                visible: world.seen(all.camera.x, all.ground, 1)
                preferredRendererType: Shape.CurveRenderer
                id: coastline
                readonly property real end: all.toShip ? sea.coast : all.course.pad + 4000
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: LinearGradient {
                        y1: 0; y2: 46
                        GradientStop { position: 0; color: "#1d1416" }
                        GradientStop { position: 1; color: "#0a0608" }
                    }
                    PathSvg { path: `M-3000 0 H${coastline.end} q 90 6 150 22 t 130 40 V${all.tall - all.ground + 62} H-3000 Z` }
                }
            }
            Rectangle {
                x: all.course.pad - 1200; y: all.ground
                width: all.toShip ? sea.coast - x : 3000; height: 1.5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00d08070" }
                    GradientStop { position: 0.4; color: "#90e0a088" }
                    GradientStop { position: 1; color: "#00d08070" }
                }
            }
            Glow {
                reach: 420
                tint: "#d0ffa860"
                x: world.engineX - reach; y: all.ground - reach + 6
                opacity: world.burn * Math.exp(-world.one.h / 120)
                visible: opacity > 0.01
                transform: Scale { origin.y: 420; yScale: 0.07 }
            }

            // Landing zone
            Rectangle {
                visible: !all.toShip && all.ending !== "none"
                x: all.course.zone - 95; y: all.ground + 3
                width: 190; height: 13; radius: 7
                color: "#4a4346"
                border.color: "#b0a8a4"; border.width: 1.5
                Repeater {
                    model: 6
                    Rectangle { required property int index; x: 3 + index * 36; y: 5; width: 3; height: 3; radius: 2; color: "#ffd890" }
                }
            }
            // Drone ship
            Item {
                visible: all.toShip
                x: all.course.zone - 52 * world.grain; y: all.ground - all.course.deck - 1
                scale: world.grain
                transformOrigin: Item.TopLeft
                Shape {
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: "transparent"; fillColor: "#39343c"; PathSvg { path: "M0 1.5 H104 L99 14 H5 Z M1 -6 H11 V2 H1 Z M93 -6 H103 V2 H93 Z" } }
                    ShapePath { strokeColor: "transparent"; fillColor: "#8d8488"; PathSvg { path: "M0 1 H104 V2.6 H0 Z" } }
                    ShapePath { strokeColor: "transparent"; fillColor: "#e8e0dc"; PathSvg { path: "M38 1 H66 V2.6 H38 Z" } }
                }
                Repeater {
                    model: [2, 10, 94, 102]
                    Rectangle { required property real modelData; x: modelData - 0.7; y: -7.4; width: 1.4; height: 1.4; radius: 0.7; color: "#ffd890" }
                }
                Glow {
                    reach: 60
                    tint: "#90ffa860"
                    x: 52 - reach; y: 1 - reach
                    opacity: world.land
                    visible: opacity > 0.01
                    transform: Scale { origin.y: 60; yScale: 0.12 }
                }
            }

            // The pad with its mount, four towers against lightning, and the frame that falls back
            Rectangle { x: all.course.pad - 75; y: all.ground - 7; width: 150; height: 9; color: "#3a3336" }
            Rectangle { x: all.course.pad - 17; y: all.ground - 14; width: 34; height: 8; color: "#5a5054" }
            Repeater {
                model: [[-88, 268, "#574b4f"], [92, 268, "#574b4f"], [-150, 330, "#857679"], [152, 330, "#857679"]]
                Mast {
                    required property var modelData
                    x: all.course.pad + modelData[0]; y: all.ground + 2
                    tall: modelData[1]
                    steel: modelData[2]
                }
            }
            Shape {
                x: all.course.pad + 17; y: all.ground - 146
                width: 20; height: 134
                scale: 1.24
                transformOrigin: Item.Bottom
                rotation: 1.5 + 11 * all.ramp(4.8, 7.2)
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "#8d7f82"; strokeWidth: 1.5; fillColor: "transparent"
                    PathSvg { path: "M2 12 L15 23 L2 34 L15 46 L2 58 L15 70 L2 82 L15 94 L2 106 L15 118 L2 132 M-5 14 H4 M-5 62 H4" }
                }
                ShapePath { strokeColor: "transparent"; fillColor: "#75686b"; PathSvg { path: "M1 4 H3.6 V134 H1 Z M14 12 H16.6 V134 H14 Z" } }
            }

            // Clouds from the pad
            Repeater {
                model: 90
                Puff {
                    required property int index
                    readonly property real u: Math.abs(Math.sin(index * 12.9898) * 43758.5453 % 1)
                    readonly property real v: (index * 0.618) % 1
                    readonly property real age: all.t - 4 - 2.2 * u
                    r: 18 + 66 * (1 - Math.exp(-Math.max(0, age) / 2.4)) * (0.6 + 0.6 * v)
                    x: all.course.pad + (index % 2 ? 1 : -1) * (18 + 190 * v) * (1 - Math.exp(-age / 1.6)) + age * 3 - r
                    y: all.ground - r * (1 + 0.5 * u) - age * 2.2 * u
                    lit: 0.9 * world.up * Math.exp(-world.one.h / 130)
                    opacity: 0.3 * Math.exp(-age / 5)
                    visible: age > 0 && opacity > 0.004
                }
            }
            // Dust of the landing
            Repeater {
                model: all.ending === "down" ? 50 : 0
                Puff {
                    required property int index
                    readonly property real v: (index * 0.618) % 1
                    readonly property real age: all.t - all.course.touch + 1.3 - 0.9 * v
                    r: 10 + 30 * (1 - Math.exp(-Math.max(0, age) / 1.5))
                    x: all.course.zone + (index % 2 ? 1 : -1) * (12 + 130 * v) * (1 - Math.exp(-age / 1.1)) - r
                    y: all.ground - all.course.deck - r * 1.05
                    lit: 0.85 * world.land
                    opacity: 0.3 * Math.exp(-age / 2.4)
                    visible: age > 0 && opacity > 0.004
                }
            }

            // The upper stage
            Glow {
                visible: world.parted
                reach: 95
                tint: "#a0ffd0a0"
                x: world.two.x + Math.sin(world.two.turn * Course.RAD) * 26 * world.twoGrain - reach
                y: world.twoY - Math.cos(world.two.turn * Course.RAD) * 26 * world.twoGrain - reach
                opacity: 0.7 * world.twoBurn
            }
            Item {
                visible: world.parted
                x: world.two.x; y: world.twoY
                rotation: world.two.turn
                scale: world.twoGrain
                transformOrigin: Item.TopLeft
                Parts.FalconSecond { x: -2.5; y: -28.25 - 26.8 }
                Plume { y: -29; wide: 4; thin: 1; power: 0.85 * world.twoBurn }
            }

            // The first stage, with the upper one on it until they part
            Glow {
                reach: 267
                tint: "#b0ffb468"
                x: world.engineX - reach; y: world.engineY - reach
                opacity: world.burn * flame.flicker
                visible: opacity > 0.01
            }
            Item {
                x: world.one.x; y: world.oneY
                rotation: world.one.turn
                scale: world.grain
                transformOrigin: Item.TopLeft
                Plume {
                    id: flame
                    y: 28
                    wide: 5
                    most: Math.max(2, (all.ground + 4 - (all.t > all.course.brake ? all.course.deck : 0) - world.engineY) / world.grain)
                    thin: Course.ramp(700, 2700, world.one.h)
                    power: world.up * (0.9 + 0.35 * all.ramp(5, 11)) + 0.62 * world.back + 0.8 * world.slow
                        + 0.8 * world.land * (1 - 0.35 * all.ramp(all.course.brake + 1.5, all.course.touch))
                }
                Parts.FalconFirst { x: -2.5; y: -28.25; used: all.t > Course.PARTING + 2; legs: all.ending === "down" ? world.legs : 0 }
                Parts.FalconSecond { x: -2.5; y: -28.25 - 26.8; visible: !world.parted }
            }
            // The cold gas from the top that turns it around, first to one side and then to the other
            Repeater {
                model: 16
                Puff {
                    required property int index
                    readonly property int side: index < 8 ? 1 : -1
                    readonly property real age: all.t - Course.PARTING - 0.9 - index % 8 * 0.07 - (index < 8 ? 0 : all.toShip ? 5 : 2)
                    readonly property real turn: world.one.turn * Course.RAD
                    r: 4 + 20 * Math.max(0, age)
                    x: world.one.x + Math.sin(turn) * 62 - side * Math.cos(turn) * (8 + 60 * age) - r
                    y: world.oneY - Math.cos(turn) * 62 - side * Math.sin(turn) * (8 + 60 * age) - r
                    opacity: 0.28 * (1 - age / 1.1)
                    visible: age > 0 && age < 1.1
                }
            }
        }
    }
}
