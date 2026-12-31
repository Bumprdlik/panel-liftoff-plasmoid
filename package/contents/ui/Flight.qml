/*
 * A launch or a landing of a rocket over the desktop, with a camera that follows it. The same animations as
 * in the panel (Rocket.qml) by the same names, only seen from the side and longer.
 * Everything is a function of the time t, so any moment can be drawn. The way is in course.js.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes
import "course.js" as Course
import "rockets.js" as Rockets

Item {
    id: all

    // The name of the animation, as in Rocket.qml
    property string act: "falconLaunch"
    // Only the end of it, when the launch has already been played
    property bool late: false
    // Only stands on the pad and waits
    property bool standing: false
    // What it means here, see course.js
    readonly property var scene: Course.sceneOf(act)
    // "falcon", "heavy", "glenn", "sls", "electron", a name from rockets.js, "super" = Starship with its booster, "star" = the ship alone
    readonly property string rocket: scene.rocket
    readonly property bool heavy: rocket === "heavy"
    readonly property bool booster: rocket === "super"
    readonly property bool ship: rocket === "star"
    readonly property bool big: booster || ship
    readonly property bool glenn: rocket === "glenn"
    readonly property bool electron: rocket === "electron"
    readonly property bool sls: rocket === "sls"
    // The numbers of a rocket from rockets.js, or null
    readonly property var look: Rockets.look(rocket)
    readonly property var sides: look?.sides ?? null
    // Its side boosters burn solid fuel
    readonly property bool solid: sls || sides?.solid === true
    readonly property bool falcon: !big && !glenn && !electron && !sls && !look
    // Far from the sea
    readonly property bool inland: look?.inland === true
    // Where the first stage lands: at sea, or on land. Starship lands in the water or in the arms of the tower.
    readonly property bool toShip: scene.toShip
    readonly property string ending: scene.ending
    readonly property bool parachute: electron && !scene.up
    readonly property bool splash: ending === "splash"
    readonly property bool blown: !standing && t >= course.boom
    // Seconds from the start of the animation
    property real t: start
    property real size: 1
    // What a panel covers at the bottom of the screen
    property real covered: 0

    // Drawn in a scene that is about 1200 units high, and scaled to the screen
    readonly property real unit: Math.max(0.1, Math.min(height / 1200 * size, width / 1300))
    readonly property real wide: width / unit
    readonly property real tall: height / unit
    readonly property var course: Course.plan(rocket, toShip, wide, tall - covered / unit, world.half, ending)
    readonly property real start: late ? Math.max(0, course.boom - 7) : course.begin
    readonly property real duration: course.boom < Course.NEVER ? course.boom + (ending === "rud" ? 13 : 10)
        : parachute ? course.brake + 26 : scene.up ? course.partedAt + (sls ? 14 : 13.5)
        : course.touch + course.landing[course.landing.length - 1].late + 8

    readonly property var camera: course.camera(t)
    readonly property real ground: tall - 46 - covered / unit
    // It appears on the wallpaper and fades away again
    property real standingShown: 0
    NumberAnimation on standingShown { running: all.standing; to: 1; duration: 1600 }
    readonly property real shown: standing ? standingShown : ramp(start, start + 1.6) * (1 - ramp(duration - 2, duration))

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

    // Many small things at once. The graphics card moves them, see shaders/bits.vert.
    component Bits: ShaderEffect {
        property real kind
        // Not int, the shader would read its bits as a fraction
        property real count
        property vector4d place
        property real until: 17
        readonly property real t: all.t
        readonly property real wide: all.wide
        readonly property real tall: all.tall
        readonly property real ground: all.ground
        readonly property real burn: world.burn
        readonly property point camera: Qt.point(all.camera.x, all.camera.y)
        readonly property point engine: Qt.point(world.engineX, world.engineY)
        width: all.wide
        height: all.tall
        mesh: GridMesh { resolution: Qt.size(2 * count - 1, 1) }
        vertexShader: "../shaders/bits.vert.qsb"
        fragmentShader: "../shaders/bits.frag.qsb"
    }
    // The same among the things that the camera leaves behind
    component WorldBits: Bits {
        x: all.camera.x
        y: -all.camera.y
    }

    // A flame, hangs from its top; thin = how high it is
    component Plume: Item {
        id: plume
        property real power: 0
        property real thin: 0
        property real wide: 5
        // The ground stops it
        property real most: 1e6
        property real reach: 1
        property real methane: 0
        property real core: 1
        readonly property real flicker: 0.93 + 0.07 * Math.sin(all.t * 71) * Math.sin(all.t * 47)
        visible: power > 0.01
        ShaderEffect {
            readonly property real thin: plume.thin
            readonly property real wide: plume.wide / width
            readonly property real methane: plume.methane
            readonly property real core: plume.core
            x: -width / 2
            width: Math.max(26, 5.2 * plume.wide)
            height: Math.min(plume.most, plume.reach * plume.power * plume.flicker * (44 + 26 * plume.thin))
            fragmentShader: "../shaders/plume.frag.qsb"
        }
    }

    // A stage with its flame and the light around it; what it looks like goes inside
    component Stage: Item {
        id: body
        default property alias parts: hull.data
        // Its place on the way, see course.js
        property var at
        readonly property var spot: at ?? { x: 0, h: 0, turn: 0 }
        property real time: all.t
        // The engines on the way up; the burns on the way down follow by themselves
        property real push: 0
        property bool returns: false
        property real light: 1
        // The solid boosters of SLS, and the hydrogen of its core, which hardly shows
        property bool solid: false
        property bool hydrogen: false
        // Of the flame; 0 = as usual
        property real wide: 0
        property real twist: 0
        property real jets: -24.5
        readonly property real back: !returns || all.toShip ? 0 : Course.ramp(all.course.turned, all.course.turned + 0.5, time) * (1 - Course.ramp(all.course.turnedEnd - 0.2, all.course.turnedEnd, time))
        readonly property real slow: !returns ? 0 : Course.ramp(all.course.entry, all.course.entry + 0.3, time) * (1 - Course.ramp(all.course.entry + 2.4, all.course.entry + 2.6, time))
        readonly property real land: returns ? world.landAt(time) : 0
        readonly property real legs: returns && !all.big && !all.electron ? Course.ramp(all.course.touch - 1.9, all.course.touch - 0.5, time) : 0
        readonly property real burn: Math.max(push, 0.6 * back, 0.75 * slow, 0.72 * land)
        x: spot.x
        y: all.ground - world.stand * (1 - all.ramp(Course.LIFTOFF, 12)) - world.half - spot.h - 1 - (all.glenn ? 4.2 : 3.6) * world.grain * legs
        Glow {
            reach: all.electron ? 190 : all.sls ? 340 : 267
            tint: "#b0ffb468"
            x: -Math.sin(body.spot.turn * Course.RAD) * world.half - reach
            y: Math.cos(body.spot.turn * Course.RAD) * world.half - reach
            opacity: body.light * body.burn * flame.flicker
            visible: opacity > 0.01
        }
        Item {
            id: hull
            rotation: body.spot.turn
            scale: world.grain
            transformOrigin: Item.TopLeft
            Jets { y: body.jets; half: all.booster ? 5.8 : all.falcon ? 2.2 : all.electron ? 1.1 : 4; reach: all.big ? 42 : all.electron ? 9 : 34; t: all.t; twist: body.twist }
            Plume {
                id: flame
                y: world.half / world.grain - 0.3
                // The parts of Electron are drawn larger
                scale: world.finer
                transformOrigin: Item.TopLeft
                wide: body.wide > 0 ? body.wide : all.big ? 10 : all.glenn || body.hydrogen ? 7.5 : body.solid ? 6 : 5
                reach: body.solid ? 2.1 : all.big ? 1.45 : all.glenn ? 1.25 : 1
                methane: all.big ? 0.55 : body.hydrogen ? 1 : all.glenn ? 0.9 : 0
                opacity: body.hydrogen ? 0.6 : 1
                most: Math.max(2, (all.ground + 4 - (all.t > all.course.brake ? all.course.deck : 0) - body.y - Math.cos(body.spot.turn * Course.RAD) * world.half) / world.grain / world.finer)
                thin: Course.ramp(700, 2700, body.spot.h)
                power: body.push * (0.9 + 0.35 * all.ramp(5, 11)) + 0.62 * body.back + 0.8 * body.slow
                    + 0.8 * body.land * (1 - 0.35 * Course.ramp(all.course.brake + 1.5, all.course.touch, body.time))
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

    component Cloud: Bits {
        property real across
        property real up
        // The nearer ones move faster
        property real near: 1
        property real strength: 0.16
        kind: 4
        count: 12
        place: Qt.vector4d(across, up, near, strength)
        visible: Math.abs(all.camera.y - up) * near < all.tall + 100
    }

    Item {
        id: picture
        width: all.wide
        height: all.tall
        scale: all.unit
        transformOrigin: Item.TopLeft
        opacity: all.shown

        // Stars come out above the clouds
        Bits { kind: 5; count: 150; visible: all.camera.y > 900 }

        Cloud { across: all.course.pad - 300; up: 1500; near: 0.6; strength: 0.1 }
        Cloud { across: all.course.pad + 900; up: 2100; near: 0.6; strength: 0.1 }
        Cloud { across: all.course.pad + 450; up: 950 }
        Cloud { across: all.course.pad - 500; up: 1250 }
        Cloud { across: all.course.pad + 1100; up: 1700; strength: 0.12 }
        // Over the sea far away
        Cloud { visible: all.toShip; across: all.course.zone * 0.55 - 100; up: 2250; near: 0.55; strength: 0.1 }
        Cloud { visible: all.toShip; across: all.course.zone - 1100; up: 2000; strength: 0.13 }
        Cloud { visible: all.toShip; across: all.course.zone - 350; up: 1500 }
        Cloud { visible: all.toShip; across: all.course.zone - 900; up: 1050 }
        Cloud { visible: all.toShip; across: all.course.zone + 350; up: 900 }

        // Everything that the camera leaves behind
        Item {
            id: world
            width: parent.width
            height: parent.height
            x: -all.camera.x
            y: all.camera.y

            // Pixels of the scene for one unit of Parts.qml; half of the first stage
            readonly property real grain: all.big ? 2.1 : all.glenn ? 2.35 : all.sls ? 2.3 : all.electron ? 6.5 : 2.6 // also all of rockets.js
            readonly property real finer: all.electron ? 0.36 : 1
            readonly property real half: (all.booster ? 42 : all.ship ? 31 : all.glenn ? 34 : all.electron ? Course.HALF_ELECTRON : all.sls ? Course.HALF_SLS : all.look ? all.look.first / 2 : 28.25) * grain
            // From the middle of the first stage to the upper one
            readonly property real joint: all.booster ? 42 : all.glenn ? 34 : all.sls ? 45.35 : all.electron ? 7.2 : all.look ? all.look.first / 2 : 26
            // How high it stands on the pad
            readonly property real stand: all.booster ? 40 : all.ship ? 0 : all.sls ? 32 : 12
            readonly property var one: all.course.watched(all.t)
            readonly property var two: all.course.second(all.t)
            // Starship parts with its engines on, so its flame is there a moment before
            readonly property bool parted: all.t >= all.course.partedAt - (all.booster ? 0.5 : 0)
            readonly property real oneY: all.ground - stand * (1 - all.ramp(Course.LIFTOFF, 12)) - half - one.h - 1
            readonly property real twoY: all.ground - 1 - half - two.h
            // It gets smaller on its way to the orbit
            readonly property real twoGrain: sizeOf(two.age)
            function sizeOf(age) {
                return grain * (1 - 0.35 * Course.ramp(all.sls ? 7 : 2, all.sls ? 15 : 9, age));
            }
            readonly property real twoBurn: all.booster ? all.ramp(all.course.partedAt - 0.5, all.course.partedAt + 0.2) : all.sls ? all.ramp(all.course.partedAt + Course.COASTS, all.course.partedAt + Course.COASTS + 0.6) : all.ramp(all.course.partedAt + 1.1, all.course.partedAt + 1.7)

            // The first stage is not there any more
            readonly property bool gone: all.blown && all.ending !== "fail"

            // When Orion throws its escape tower away
            readonly property real bareAt: Course.PARTING + 3.2

            // The burns: up, back to the land, before the thick air, and the landing
            readonly property real up: all.ship || all.blown || all.ending === "rud" ? 0 : (all.solid ? 0.25 * all.ramp(3.6, 4.4) + 0.75 * all.ramp(4.85, 5.1) : all.ramp(3.6, 5)) * (1 - all.ramp(Course.CUTOFF - 0.15, Course.CUTOFF))
            readonly property real back: all.toShip ? 0 : all.ramp(all.course.turned, all.course.turned + 0.5) * (1 - all.ramp(all.course.turnedEnd - 0.2, all.course.turnedEnd))
            readonly property real slow: all.ramp(all.course.entry, all.course.entry + 0.3) * (1 - all.ramp(all.course.entry + 2.4, all.course.entry + 2.6))
            // A lost one has no landing burn worth the name
            readonly property real land: landAt(all.t)
            function landAt(t) {
                return all.electron ? 0 : (all.ending === "lost" ? 0.45 : 1) * Course.ramp(all.course.brake - 0.2, all.course.brake + 0.3, t) * (1 - Course.ramp(all.course.touch - 0.05, all.course.touch + 0.25, t));
            }
            readonly property real burn: Math.max(up, 0.6 * back, 0.75 * slow, 0.72 * land)
            readonly property real engineX: one.x - Math.sin(one.turn * Course.RAD) * half
            readonly property real engineY: oneY + Math.cos(one.turn * Course.RAD) * half

            // Smoke along the way up; the wind pulls it apart
            WorldBits { kind: 0; count: 302; place: Qt.vector4d(all.course.pad, 0, all.booster ? 1.5 : all.heavy || all.glenn ? 1 : all.electron ? -0.8 : all.sls ? 2.2 : all.solid ? 1.9 : all.sides ? 0.7 : 0, world.half); until: all.ending === "break" ? all.course.boom - Course.LIFTOFF : 17; visible: all.scene.up && all.ending !== "rud" && all.t > Course.LIFTOFF }

            // Light over the ground
            Glow {
                reach: 520
                tint: "#c0ff9a50"
                x: world.engineX - reach; y: all.ground - reach + 20
                opacity: world.burn * Math.exp(-world.one.h / 170)
                visible: opacity > 0.01
                transform: Scale { origin.y: 520; yScale: 0.32 }
            }

            // Electron on its parachute, behind the surface of the sea so that it can sink into it. It is drawn from
            // the left, but here it comes from there and the helicopter from the sea.
            Loader {
                active: all.parachute && all.t >= all.course.brake
                sourceComponent: Recovery {
                    x: all.course.first(all.t, 0).x
                    y: all.ground - 1 + 17 * Course.ramp(5, 10, t)
                    transform: Scale { xScale: -world.grain; yScale: world.grain }
                    act: all.ending === "heli" ? "electronHeli" : all.ending === "drop" ? "electronDrop" : "electronSplash"
                    t: all.t - all.course.brake
                    from: all.course.from
                    edge: all.wide / 2 / world.grain
                }
            }

            // The sea begins behind the pad. Only the part in the picture is drawn.
            Item {
                id: sea
                // The ship comes down in the middle of the Indian Ocean
                readonly property real coast: all.ship ? -1e6 : all.inland ? 1e6 : all.course.pad + 700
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
            }
            WorldBits { kind: 6; count: 90; place: Qt.vector4d(sea.coast, 0, 0, 0); visible: sea.visible && all.camera.y < 60 }
            // The land, with a beach when there is the sea
            Shape {
                y: all.ground
                visible: all.camera.y < 200 && !(all.ship && all.toShip)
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
                    PathSvg { path: `M-3000 0 H${Math.max(-2900, Math.min(30000, coastline.end))} q 90 6 150 22 t 130 40 V${all.tall - all.ground + 62} H-3000 Z` }
                }
            }
            Rectangle {
                visible: coastline.visible
                x: all.course.pad - 1200; y: all.ground
                width: all.toShip && !all.inland ? sea.coast - x : 3000; height: 1.5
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

            // Where it lands: two places for Falcon Heavy
            Repeater {
                model: all.course.landing
                Item {
                    id: place
                    required property var modelData
                    // Landing zone
                    Rectangle {
                        visible: !all.toShip && !all.big
                        x: place.modelData.zone - 95; y: all.ground + 3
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
                        id: droneShip
                        visible: all.toShip && !all.big && !all.electron && !all.sls && !all.look && !all.splash
                        // Jacklyn of Blue Origin is longer
                        readonly property real along: world.grain * (all.glenn ? 1.25 : 1)
                        x: place.modelData.zone - 52 * along; y: all.ground - all.course.deck - 1
                        transform: Scale { xScale: droneShip.along; yScale: world.grain }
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
                            opacity: world.landAt(all.t - place.modelData.late)
                            visible: opacity > 0.01
                            transform: Scale { origin.y: 60; yScale: 0.12 }
                        }
                    }
                }
            }

            Gantry {
                visible: all.glenn
                x: all.course.pad + 8.5 * world.grain; y: all.ground - (tall + 5) * world.grain
                scale: world.grain
                transformOrigin: Item.TopLeft
                tall: 112
                arms: [[52, 5], [78, 5], [100, 5]]
                away: all.ramp(4.3, 5.4)
                steel: "#75686b"
            }
            // The pad of Electron is as small as the rocket
            Gantry {
                visible: all.electron
                x: all.course.pad + 2 * world.grain; y: all.ground - 6 - tall * scale
                scale: 0.3 * world.grain
                transformOrigin: Item.TopLeft
                tall: 70
                arms: [[34, 4], [60, 4]]
                away: all.ramp(4.3, 5.4)
                steel: "#75686b"
            }
            Gantry {
                readonly property real gap: 3.5
                visible: all.look !== null
                x: all.course.pad + (gap + (all.look ? Rockets.reach(all.look) : 0)) * world.grain; y: all.ground - (tall + 5) * world.grain
                scale: world.grain
                transformOrigin: Item.TopLeft
                tall: all.look ? all.look.first + all.look.upper + 1 : 0
                arms: all.look ? Rockets.arms(all.look, gap) : []
                away: all.ramp(4.3, 5.4)
                steel: "#75686b"
            }
            // SLS stands on its mobile launcher with a tall tower
            Gantry {
                visible: all.sls
                x: all.course.pad + 15 * world.grain; y: all.ground - (tall + 12) * world.grain
                scale: world.grain
                transformOrigin: Item.TopLeft
                tall: 132
                arms: [[86, 10], [98, 12], [109, 12]]
                away: all.ramp(4.3, 5.4)
                steel: "#75686b"
            }
            Shape {
                visible: all.sls
                x: all.course.pad; y: all.ground
                scale: world.grain
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "transparent"; fillColor: "#5a5054"; PathSvg { path: "M-25 -14 H31 V-8 H-25 Z M-23 -8 H-17 L-15 0 H-25 Z M23 -8 H29 L31 0 H21 Z" } }
                ShapePath { strokeColor: "transparent"; fillColor: "#8d7f82"; PathSvg { path: "M-25 -14.2 H31 V-13.2 H-25 Z" } }
            }
            // The pad with its mount, four towers against lightning, and the frame that falls back
            Rectangle { visible: !all.big; x: all.course.pad - width / 2; y: all.ground - 7; width: all.electron ? 116 : all.sls ? 210 : 150; height: 9; color: "#3a3336" }
            Rectangle { visible: !all.big && !all.sls; x: all.course.pad - width / 2; y: all.ground - 14; width: all.heavy ? 62 : all.look ? 2 * world.grain * Rockets.reach(all.look) + 18 : all.glenn ? 46 : all.electron ? 26 : 34; height: 8; color: "#5a5054" }
            Repeater {
                model: all.big ? [] : all.electron ? [[-66, 205, "#574b4f"], [78, 205, "#574b4f"]]
                    : all.sls ? [[-150, 400, "#574b4f"], [205, 400, "#574b4f"], [-215, 440, "#857679"]] : [[-88, 268, "#574b4f"], [92, 268, "#574b4f"], [-150, 330, "#857679"], [152, 330, "#857679"]]
                Mast {
                    required property var modelData
                    x: all.course.pad + modelData[0]; y: all.ground + 2
                    tall: modelData[1]
                    steel: modelData[2]
                }
            }
            // Starbase: the launch table and the tower. It is on the side from which nothing comes.
            Shape {
                visible: all.booster || (all.ship && !all.toShip)
                x: all.course.pad; y: all.ground
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: "transparent"; fillColor: "#5a5054"; PathSvg { path: "M-44 -38 H44 V-27 H-44 Z M-40 -27 H-31 L-35 1 H-46 Z M40 -27 H31 L35 1 H46 Z M-14 -27 H-7 V1 H-16 Z M14 -27 H7 V1 H16 Z" } }
                ShapePath { strokeColor: "transparent"; fillColor: "#8d7f82"; PathSvg { path: "M-44 -38.5 H44 V-36 H-44 Z" } }
            }
            Tower {
                id: tower
                readonly property int side: all.ship ? 1 : -1
                visible: all.booster || (all.ship && !all.toShip)
                x: all.course.pad + side * 28 * world.grain
                y: all.ground - 176 * world.grain + 2
                transform: Scale { xScale: tower.side * world.grain; yScale: world.grain }
                grip: all.booster && all.t < Course.PARTING ? 1 - all.ramp(2.5, 4) : all.ramp(all.course.touch - 1.5, all.course.touch)
                steel: "#4d4246"; web: "#6d5e62"; edge: "#a08f92"; far: "#6a5c60"
            }
            Shape {
                visible: all.falcon
                x: all.course.pad + (all.heavy ? 31 : 17); y: all.ground - 146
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

            // Smoke from the pad and dust of the landing
            WorldBits {
                kind: 1; count: all.booster || all.solid ? 130 : all.electron ? 56 : 90
                // The old Long Marches make orange smoke
                place: Qt.vector4d(all.course.pad, world.up * Math.exp(-world.one.h / 130), all.look?.fuel === "toxic" && !all.solid ? 1 : 0, 0)
                visible: all.scene.up && all.ending !== "rud" && all.t > 4 && all.t < 40
            }
            Repeater {
                model: all.course.landing
                WorldBits {
                    required property var modelData
                    // Those that hang on the tower only stir the dust below
                    // The water splashes only when Electron falls into it, no engine blows there before
                    readonly property real touch: all.course.touch + modelData.late + (all.electron ? 1.1 : 0)
                    opacity: all.big && !all.toShip ? 0.45 : 1
                    kind: 2; count: 50
                    place: Qt.vector4d(modelData.zone, world.landAt(all.t - modelData.late), touch, all.course.deck)
                    visible: all.t > touch - 1.5
                }
            }

            // A stage that falls over in the water
            WorldBits {
                kind: 2; count: 50
                place: Qt.vector4d(all.course.zone + world.half, 0, all.course.touch + 4.1, 0)
                visible: (all.splash || (all.big && all.toShip && all.ending === "down")) && all.t > all.course.touch + 2.6
            }

            // The upper stage
            Glow {
                visible: world.parted && !all.blown
                reach: 95
                tint: all.glenn || all.sls || all.look?.lightUpper ? "#90a8c8ff" : "#a0ffd0a0"
                x: world.two.x + Math.sin(world.two.turn * Course.RAD) * world.joint * world.twoGrain - reach
                y: world.twoY - Math.cos(world.two.turn * Course.RAD) * world.joint * world.twoGrain - reach
                opacity: 0.7 * world.twoBurn
            }
            Item {
                visible: world.parted && !all.blown
                x: world.two.x; y: world.twoY
                rotation: world.two.turn
                scale: world.twoGrain
                transformOrigin: Item.TopLeft
                Parts.FalconSecond { visible: all.falcon; x: -2.5; y: -28.25 - 26.8 }
                Parts.GlennSecond { visible: all.glenn; x: -4.2; y: -34 - 48.6 }
                Loader { active: all.look !== null; x: -width / 2; y: -world.joint - height; sourceComponent: Parts.MadeUpper { look: all.look } }
                Parts.SlsUpper {
                    visible: all.sls
                    x: -5; y: -45.35 - height
                    bare: Math.max(0, all.t - world.bareAt)
                    arrays: Course.ramp(1.2, 4.6, world.two.age)
                }
                Parts.ElectronSecond {
                    visible: all.electron
                    x: -1.1; y: -14.2
                    open: Math.max(0, world.two.age - 3.4)
                    lighter: Math.max(0, world.two.age - 8)
                }
                // Under the ship, so that before the stages part it only leaks out between them
                // The hydrogen of New Glenn hardly shows
                Plume {
                    y: all.big ? -42.5 : all.glenn ? -34.5 : all.sls ? -45.5 : all.electron ? -7.3 : all.look ? -world.joint - 0.5 : -29
                    scale: world.finer
                    transformOrigin: Item.TopLeft
                    wide: all.big ? 9 : all.glenn ? 6 : all.sls ? 3 : 4
                    reach: all.big ? 1.3 : 1
                    methane: all.big ? 0.55 : all.glenn || all.sls || all.look?.lightUpper ? 1 : 0
                    opacity: all.glenn || all.sls || all.look?.lightUpper ? 0.6 : 1
                    thin: 1
                    power: 0.85 * world.twoBurn
                }
                Parts.Starship { visible: all.big; x: -6; y: -42 - 62; t: all.t; transform: Scale { origin.x: 6; xScale: -1 } }
            }

            // The glowing air behind the ship when it comes back from the orbit
            Item {
                id: wake
                readonly property real heat: all.ship ? all.ramp(0.4, 3) * (1 - all.ramp(8, 12.5)) : 0
                readonly property var before: all.course.first(all.t - 0.1, 0)
                visible: heat > 0.01
                x: world.one.x; y: world.oneY
                rotation: Math.atan2(world.one.x - before.x, world.one.h - before.h) / Course.RAD
                scale: world.grain
                transformOrigin: Item.TopLeft
                Plume { y: 0; wide: 24; thin: 0.6; reach: 2.8; methane: 0.75; core: 0; power: wake.heat; opacity: 0.6 }
                // Hot air pressed together in front of the belly
                Glow {
                    readonly property real quiver: 0.88 + 0.12 * Math.sin(all.t * 23) * Math.sin(all.t * 14)
                    reach: 62; x: -reach; y: -reach - 9
                    tint: "#ffffb890"
                    opacity: wake.heat * quiver
                    transform: Scale { origin.x: 62; origin.y: 62; yScale: 0.42 }
                }
                Glow { reach: 100; x: -reach; y: -reach - 8; tint: "#b0ff7a60"; opacity: 0.8 * wake.heat }
            }

            // The core of a rocket with side boosters, with the upper stage on it until they part
            Stage {
                visible: (all.heavy || all.sls || all.sides) && !world.gone
                hydrogen: all.sls || all.look?.fuel === "hydrogen"
                wide: all.look ? 0.8 * all.look.wide : 0
                // LVM3 leaves the ground on its side boosters alone
                readonly property real lit: all.look?.lateCore ? Course.CUTOFF - 1.6 : 3.6
                at: all.course.core(all.t)
                push: all.ending === "rud" ? 0 : all.ramp(lit, lit + 1.4) * (1 - all.ramp(all.course.partedAt - 0.55, all.course.partedAt - 0.4))
                light: all.sls ? 0.6 - 0.3 * all.ramp(Course.CUTOFF, Course.PARTING + 1) : 0.6
                Parts.FalconFirst { visible: all.heavy; x: -2.5; y: -28.25 }
                Loader { active: all.sides !== null; x: -width / 2; y: -height / 2; sourceComponent: Parts.MadeFirst { look: all.look } }
                Loader { active: all.sides !== null; visible: !world.parted; x: -width / 2; y: -world.joint - height; sourceComponent: Parts.MadeUpper { look: all.look } }
                Parts.FalconSecond { x: -2.5; y: -28.25 - 26.8; visible: all.heavy && !world.parted }
                Parts.SlsCore { visible: all.sls; x: -5; y: -45.35 }
                Parts.SlsUpper { visible: all.sls && !world.parted; x: -5; y: -45.35 - height; bare: Math.max(0, all.t - world.bareAt) }
            }

            // What lands: the first stage, or the side boosters. Falcon 9 has the upper stage on it until they part.
            Repeater {
                model: all.course.landing
                Stage {
                    id: stage
                    required property var modelData
                    visible: !world.gone && (!all.parachute || all.t < all.course.brake)
                    readonly property int side: modelData.side
                    // The second booster is a little late
                    time: all.t - all.course.late(all.t, side)
                    at: all.course.first(all.t, side)
                    // The solid boosters burn out slowly
                    push: all.solid && all.ending !== "rud" ? all.ramp(4.85, 5.1) * (1 - 0.75 * all.ramp(Course.CUTOFF - 1, Course.CUTOFF)) * (1 - all.ramp(Course.PARTING - 0.3, Course.PARTING + 0.15)) : world.up
                    solid: all.solid
                    wide: all.sides ? 1.25 * all.sides.size[0] : all.look ? 0.9 * all.look.wide : 0
                    twist: all.course.twist(all.t, side)
                    // Under the nose cone of a side booster
                    jets: side !== 0 ? -20.8 : all.booster ? -39.5 : all.ship ? -22 : all.glenn ? -24 : all.electron ? -6.4 : -24.5
                    returns: !all.look
                    light: all.heavy && all.t < Course.PARTING ? 0.35 : all.sls || all.sides ? 0.6 : 1
                    Parts.SuperHeavy { visible: all.booster; fine: true; x: -6; y: -42 }
                    Parts.Starship { visible: all.booster && !world.parted; x: -6; y: -42 - 62; transform: Scale { origin.x: 6; xScale: -1 } }
                    Parts.Starship {
                        visible: all.ship
                        x: -6; y: -31
                        transform: Scale { origin.x: 6; xScale: -1 }
                    }
                    Parts.FalconFirst {
                        visible: all.falcon
                        x: -2.5; y: 28.25 - height
                        side: stage.side !== 0
                        used: all.t > Course.PARTING + 2
                        legs: stage.legs
                    }
                    Parts.FalconSecond { x: -2.5; y: -28.25 - 26.8; visible: all.falcon && !all.heavy && !world.parted }
                    Parts.GlennFirst { visible: all.glenn; x: -4.2; y: -34; legs: stage.legs }
                    Parts.GlennSecond { visible: all.glenn && !world.parted; x: -4.2; y: -34 - 48.6 }
                    Parts.SlsBooster { visible: all.sls; x: -2.2; y: 45.35 - height }
                    Loader { active: all.sides !== null; x: -width / 2; y: world.joint - height; sourceComponent: Parts.MadeSide { look: all.look; facing: stage.side } }
                    Loader { active: all.look !== null && !all.sides; x: -width / 2; y: -height / 2; sourceComponent: Parts.MadeFirst { look: all.look } }
                    Loader { active: all.look !== null && !all.sides; visible: !world.parted; x: -width / 2; y: -world.joint - height; sourceComponent: Parts.MadeUpper { look: all.look } }
                    Parts.ElectronFirst { visible: all.electron; x: -1.1; y: -7.2 }
                    Parts.ElectronSecond { visible: all.electron && !world.parted; x: -1.1; y: -14.2 }
                }
            }
            // What is left when it blows up
            Loader {
                active: all.blown
                sourceComponent: Item {
                    id: fire
                    readonly property bool upper: all.ending === "fail"
                    readonly property var at: upper ? all.course.second(all.course.boom) : all.course.first(all.course.boom, 0)
                    readonly property var drift: all.course.wreck(all.t)
                    readonly property real grain: upper ? world.sizeOf(at.age) : world.grain
                    // From the middle of the first stage to the engines
                    readonly property real below: upper ? -world.joint * grain : world.half
                    readonly property real standing: world.stand * (1 - Course.ramp(Course.LIFTOFF, 12, all.course.boom))
                        + (all.ending !== "lost" || all.big ? 0 : (all.glenn ? 4.2 : 3.6) * world.grain)
                    readonly property point base: Qt.point(at.x + drift.x - Math.sin(at.turn * Course.RAD) * below,
                        all.ground - standing - world.half - 1 - at.h - drift.h + Math.cos(at.turn * Course.RAD) * below)
                    readonly property bool air: upper || all.ending === "break"
                    readonly property real floor: all.ground - (all.ending === "lost" ? all.course.deck : 0)
                    // It lights up the ground and the clouds of dust
                    Glow {
                        reach: 700
                        tint: "#d0ff9a50"
                        x: fire.base.x - reach; y: fire.base.y - reach - 60
                        opacity: 0.9 * Math.exp(-(all.t - all.course.boom) / 1.4)
                        visible: opacity > 0.01
                    }
                    WorldBits {
                        kind: 7; count: 18 * 12
                        place: Qt.vector4d(fire.base.x + 30 * Math.sin(fire.at.turn * Course.RAD) * fire.grain, fire.base.y - 30 * Math.cos(fire.at.turn * Course.RAD) * (all.electron ? 0.3 : 1) * fire.grain,
                            all.course.boom, all.electron ? 1.2 : 0.8 * fire.grain)
                        until: fire.air ? 1e6 : fire.floor
                    }
                    Wreck {
                        rocket: all.rocket
                        what: fire.upper ? "upper" : all.ending === "lost" ? "first" : "all"
                        air: fire.air
                        age: all.t - all.course.boom
                        grain: fire.grain
                        base: fire.base
                        turn: fire.at.turn
                        floor: fire.floor
                    }
                }
            }
            // The arm in front of what it holds
            Tower.Arm {
                visible: tower.visible
                x: tower.x; y: tower.y + 44 * world.grain
                grip: tower.grip
                steel: "#3e3438"
                transform: Scale { xScale: tower.side * world.grain * (0.72 + 0.28 * tower.grip); yScale: world.grain }
            }
        }
    }
}
