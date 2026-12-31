/*
 * Parts of the rockets, all in one scale: 1.19 units are one metre. Only Falcon and the thin Long Marches are
 * about a tenth and Electron a half thicker than they should be, so that they do not get lost in a thin panel.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    // A white tube with a light from the left
    component Tube: Rectangle {
        property color dark: "#a4abb3"
        property color light: "#ffffff"
        antialiasing: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: dark }
            GradientStop { position: 0.4; color: light }
            GradientStop { position: 1; color: Qt.darker(dark, 1.06) }
        }
    }

    component Outline: Shape {
        id: outline
        property string path
        property real wide: width
        property color dark: "#a4abb3"
        property color light: "#ffffff"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; x2: outline.wide
                GradientStop { position: 0; color: outline.dark }
                GradientStop { position: 0.4; color: outline.light }
                GradientStop { position: 1; color: Qt.darker(outline.dark, 1.06) }
            }
            PathSvg { path: outline.path }
        }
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

    // First stage of Starship: 71 m
    component SuperHeavy: Item {
        // Welds between the rings, too small for a panel
        property bool fine: false
        width: 12
        height: 84
        Steel { width: 12; height: 84 }
        Repeater {
            model: parent.fine ? 17 : 0
            Rectangle { required property int index; y: 7 + 4.4 * index; width: 12; height: 0.3; color: "#50565e68" }
        }
        Rectangle { y: 0; width: 12; height: 4; color: "#5a626b" }
        // The open ring for the hot staging
        Repeater {
            model: parent.fine ? 5 : 0
            Rectangle { required property int index; x: 0.8 + 2.3 * index; y: 0.8; width: 1.2; height: 2.4; color: "#23282e" }
        }
        // Grid fins
        Rectangle { x: -6; y: 7; width: 6; height: 5; color: "#6b747e"; antialiasing: true }
        Rectangle { x: 12; y: 7; width: 6; height: 5; color: "#6b747e"; antialiasing: true }
        Rectangle { y: 40; width: 12; height: 0.8; color: "#7a828b" }
        // Chines along the lower half, and the engines
        Rectangle { x: -1.8; y: 50; width: 2.6; height: 30; radius: 1; color: "#77705f"; antialiasing: true }
        Rectangle { x: 11.2; y: 50; width: 2.6; height: 30; radius: 1; color: "#77705f"; antialiasing: true }
        Rectangle { x: 0; y: 80; width: 12; height: 4; color: "#2e353c"; antialiasing: true }
    }

    // Starship itself: 52 m, with the heat shield on the left
    component Starship: Item {
        id: starship
        // Glow of the heat shield in the thin air high above
        property real heat: 0
        property real t: 0
        width: 12
        height: 62
        Rectangle {
            x: -13; y: -4; width: 20; height: 70; radius: 10
            opacity: starship.heat * (0.85 + 0.15 * Math.sin(starship.t * 23))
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

    // First stage of Falcon with the interstage: 47.5 m
    component FalconFirst: Item {
        id: first
        // 0 = legs folded, 1 = legs out
        property real legs: 0
        // Soot and open grid fins
        property bool used: false
        // A side booster of Falcon Heavy: a nose cone in place of the interstage
        property bool side: false
        width: 5
        height: side ? 54 : 56.5
        Tube { y: first.side ? 6 : 0; width: 5; height: parent.height - y }
        Outline { visible: first.side; width: 5; height: 6.2; path: "M0 6.2 C0 3 1.2 0.8 2.5 0 C3.8 0.8 5 3 5 6.2 Z" }
        Rectangle {
            visible: first.used
            y: first.height - 32; width: 5; height: 32; antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0; color: "#00302c28" }
                GradientStop { position: 0.4; color: "#80302c28" }
                GradientStop { position: 1; color: "#b0302c28" }
            }
        }
        Rectangle { visible: !first.side; width: 5; height: 8; color: "#23282e"; antialiasing: true }
        Repeater {
            model: [-1, 1]
            Item {
                required property int modelData
                Rectangle {
                    x: modelData < 0 ? (first.used ? -2.8 : -0.7) : (first.used ? 5 : 4.9)
                    y: first.side ? 7 : 5.6; width: first.used ? 2.8 : 0.8; height: 2.6
                    color: "#3a4149"; antialiasing: true
                }
                Rectangle {
                    x: modelData < 0 ? -0.8 : 3.8
                    y: first.height - 14.5; width: 2; height: 13; radius: 0.7
                    color: "#23282e"; antialiasing: true
                    transformOrigin: Item.Bottom
                    rotation: modelData * 115 * first.legs
                }
            }
        }
        Rectangle { y: first.height - 1.9; width: 5; height: 1.9; color: "#23282e"; antialiasing: true }
    }

    // Second stage of Falcon with the fairing: 22.5 m
    component FalconSecond: Item {
        width: 5
        height: 26.8
        Outline {
            x: -1.2; width: 7.4; height: 26.8
            path: "M1.2 26.8 V17.4 L0 15.6 V6.6 C0 3 2 0.6 3.7 0 C5.4 0.6 7.4 3 7.4 6.6 V15.6 L6.2 17.4 V26.8 Z"
        }
        Rectangle { x: -1.2; y: 15.4; width: 7.4; height: 0.5; color: "#8b939c" }
        Rectangle { y: 17.4; width: 5; height: 0.5; color: "#8b939c" }
    }

    // First stage of the little Electron, frosted by the cold oxygen: 12.1 m
    component ElectronFirst: Item {
        width: 2.2
        height: 14.4
        Rectangle { x: 0.3; y: 13.6; width: 1.6; height: 0.8; color: "#5b626a"; antialiasing: true }
        Tube { width: 2.2; height: 13.8; dark: "#8b939c"; light: "#eef1f4" }
        Tube { width: 2.2; height: 1.7; dark: "#15181c"; light: "#4a525b" }
        Tube { y: 9.4; width: 2.2; height: 4.4; dark: "#15181c"; light: "#4a525b" }
    }

    // Second stage with the fairing: 5.9 m
    component ElectronSecond: Item {
        id: electron
        // Seconds since the fairing opened, and since the empty batteries were thrown away; 0 = not yet
        property real open: 0
        property real lighter: 0
        width: 2.2
        height: 7
        Outline { visible: electron.open <= 0; width: 2.2; height: 7; dark: "#15181c"; light: "#4a525b"; path: "M0 7 V2.6 C0 1.3 0.5 0.4 1.1 0 C1.7 0.4 2.2 1.3 2.2 2.6 V7 Z" }
        Item {
            visible: electron.open > 0
            // The satellite on the kick stage
            Rectangle { x: 0.6; y: 1.5; width: 1; height: 1.7; color: "#b9c0c8"; antialiasing: true }
            Rectangle { x: 0.35; y: 1.7; width: 0.3; height: 1.3; color: "#3d5f9c"; antialiasing: true }
            Rectangle { x: 1.55; y: 1.7; width: 0.3; height: 1.3; color: "#3d5f9c"; antialiasing: true }
            Rectangle { x: 0.5; y: 3.2; width: 1.2; height: 1; color: "#d2a548"; antialiasing: true }
            Tube { y: 4.2; width: 2.2; height: 2.8; dark: "#15181c"; light: "#4a525b" }
            // The two halves only fly on, so the stage leaves them behind
            Repeater {
                model: [-1, 1]
                Item {
                    id: shell
                    required property int modelData
                    x: 1.1 + modelData * (2.6 * electron.open + 0.5 * electron.open ** 2)
                    y: 4.2 + 3.6 * electron.open ** 2
                    rotation: modelData * (70 * electron.open + 8 * electron.open ** 2)
                    transformOrigin: Item.TopLeft
                    visible: electron.open < 6
                    Outline {
                        x: -1.1; y: -4.2
                        width: 1.1; height: 4.2; wide: 2.2; dark: "#15181c"; light: "#5d6771"
                        path: "M1.1 0 C0.5 0.4 0 1.3 0 2.6 V4.2 H1.1 Z"
                        transform: Scale { origin.x: 1.1; xScale: -shell.modelData }
                    }
                }
            }
            Repeater {
                model: [-1, 1]
                Rectangle {
                    required property int modelData
                    visible: electron.lighter > 0 && electron.lighter < 6
                    x: 0.6 + modelData * (0.9 + 2 * electron.lighter); y: 5.4 + 4 * electron.lighter ** 2
                    width: 1; height: 1.2; radius: 0.2
                    rotation: modelData * 110 * electron.lighter
                    color: "#c3c9cf"; antialiasing: true
                }
            }
        }
        Tube { y: 4.7; width: 2.2; height: 1.8; dark: "#8f1c16"; light: "#e8473a" }
    }

    // New Glenn's first stage with the interstage: 57.5 m
    component GlennFirst: Item {
        id: glenn
        property real legs: 0
        width: 8.4
        height: 68
        Shape {
            preferredRendererType: Shape.CurveRenderer
            // Fins at the top and the strakes along the engines
            ShapePath {
                strokeColor: "transparent"; fillColor: "#16264a"
                PathSvg { path: "M0.5 1.8 L-2.6 3.4 V6.6 L0.5 8 Z M7.9 1.8 L11 3.4 V6.6 L7.9 8 Z" }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: "#aab2bc"
                PathSvg { path: "M0.5 42 L-2.4 50 V58 L0.5 60.5 Z M7.9 42 L10.8 50 V58 L7.9 60.5 Z" }
            }
        }
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                x: modelData < 0 ? 0 : 6.6
                y: 56; width: 1.8; height: 11
                visible: glenn.legs > 0
                color: "#16264a"; antialiasing: true
                transformOrigin: Item.Bottom
                rotation: modelData * 118 * glenn.legs
            }
        }
        Tube { width: 8.4; height: 68 }
        Tube { width: 8.4; height: 8.6; dark: "#0f1c3a"; light: "#2f4a86" }
        Tube { y: 56; width: 8.4; height: 12; dark: "#0f1c3a"; light: "#2f4a86" }
        // The name, too small to read
        Rectangle { x: 3.5; y: 15; width: 1.1; height: 9; color: "#3563c9"; opacity: 0.75; antialiasing: true }
        Rectangle { x: 3; y: 34; width: 2; height: 14; color: "#2456c4"; opacity: 0.85; antialiasing: true }
    }

    // Second stage with the big fairing: 40.5 m
    component GlennSecond: Item {
        width: 8.4
        height: 48.6
        Outline {
            width: 8.4; height: 48.6
            path: "M0 48.6 V13 C0 6 2 1.6 4.2 0 C6.4 1.6 8.4 6 8.4 13 V48.6 Z"
        }
        Rectangle { y: 26; width: 8.4; height: 0.5; color: "#9aa2ab" }
        Rectangle { y: 47.9; width: 8.4; height: 0.7; color: "#9aa2ab" }
        // The feather
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"; fillColor: "#1d3f94"
                PathSvg { path: "M0 41.5 C2.6 40.6 5.6 38 8.4 33.2 V36.4 C6 40.4 3 42.6 0 43.6 Z" }
            }
        }
    }

    // Core stage of SLS with the orange cone on its top: 74.8 m
    component SlsCore: Item {
        width: 10
        height: 90.7
        Repeater {
            model: 3
            Outline {
                required property int index
                x: 0.9 + 2.9 * index; y: 86.7; width: 2.4; height: 4
                dark: "#30363c"; light: "#7b848c"
                path: "M0.6 0 H1.8 L2.4 4 H0 Z"
            }
        }
        Outline { width: 10; height: 12.2; dark: "#a3480f"; light: "#f0913a"; path: "M0 12.2 V10 L1.7 0 H8.3 L10 10 V12.2 Z" }
        Tube { y: 12.1; width: 10; height: 75.4; dark: "#a3480f"; light: "#f0913a" }
        // Ribs between the tanks, the seams, and the white skirt of the engines
        Repeater {
            model: [27.6, 29.1, 30.6, 32.1, 33.6]
            Rectangle { required property real modelData; y: modelData; width: 10; height: 0.5; color: "#7d350a"; opacity: 0.55 }
        }
        Rectangle { y: 58; width: 10; height: 0.4; color: "#7d350a"; opacity: 0.5 }
        Tube { y: 81.6; width: 10; height: 5.9; dark: "#a89a8b"; light: "#efe3d3" }
    }

    // Everything above: the upper stage, Orion and its escape tower
    component SlsUpper: Item {
        id: orion
        // Seconds since the escape tower left with its cover, 0 = not yet, and how far the solar arrays are unfolded
        property real bare: 0
        property real arrays: 0
        width: 10
        height: 27.8
        Item {
            visible: orion.bare > 0
            // Two of the four arrays are seen from the side
            Repeater {
                model: [-1, 1]
                Item {
                    required property int modelData
                    visible: orion.arrays > 0
                    x: 5 + modelData * 3.3; y: 18.6
                    transform: Scale { xScale: modelData * orion.arrays }
                    Rectangle { y: 0.55; width: 16; height: 0.3; color: "#c9ced4"; antialiasing: true }
                    Repeater {
                        model: 3
                        Rectangle { required property int index; x: 1.2 + 5 * index; y: -0.7; width: 4.6; height: 2.8; color: "#2f4f94"; border.color: "#93a8d8"; border.width: 0.3; antialiasing: true }
                    }
                }
            }
            Outline { width: 10; height: 27.8; path: "M1.7 27.8 V16.8 H8.3 V27.8 Z" }
            Outline { width: 10; height: 17; wide: 8.4; dark: "#8d8378"; light: "#e9e2d8"; path: "M1.9 16.8 L3.9 12.7 Q5 12.2 6.1 12.7 L8.1 16.8 Z" }
        }
        // The tower flies ahead and to the side
        Item {
            visible: orion.bare > 0 && orion.bare < 4
            x: 9 * orion.bare ** 2; y: -26 * orion.bare ** 1.7
            width: 10; height: 16.6
            rotation: 24 * orion.bare
            Repeater {
                model: [-1, 1]
                Rectangle {
                    required property int modelData
                    x: 4.6 + modelData * 1.1; y: 3
                    width: 0.8; height: 7; radius: 0.4
                    rotation: -modelData * 14
                    color: "#ffd08a"; opacity: Math.max(0, 1 - orion.bare / 1.3); antialiasing: true
                }
            }
            Outline { width: 10; height: 16.6; path: "M1.7 16.6 C2 14 4 12.4 4.35 9.6 V8.6 L3.7 7.4 H4.3 V1.4 L5 0 L5.7 1.4 V7.4 H6.3 L5.65 8.6 V9.6 C6 12.4 8 14 8.3 16.6 Z" }
        }
        Outline { visible: orion.bare <= 0; width: 10; height: 27.8; path: "M1.7 27.8 V16.6 C2 14 4 12.4 4.35 9.6 V8.6 L3.7 7.4 H4.3 V1.4 L5 0 L5.7 1.4 V7.4 H6.3 L5.65 8.6 V9.6 C6 12.4 8 14 8.3 16.6 V27.8 Z" }
        Rectangle { x: 1.7; y: 21; width: 6.6; height: 0.5; color: "#8b939c" }
        Rectangle { x: 1.7; y: 16.6; width: 6.6; height: 0.4; color: "#8b939c" }
        // NASA
        Rectangle { x: 3; y: 18; width: 3.6; height: 1.2; radius: 0.4; color: "#d8321f" }
    }

    // Solid booster of SLS: 54 m
    component SlsBooster: Item {
        width: 4.4
        height: 64
        Outline { width: 4.4; height: 64; dark: "#a4abb3"; path: "M0 7 C0.6 4 1.5 1.4 2.2 0 C2.9 1.4 3.8 4 4.4 7 V59 L5.2 64 H-0.8 L0 59 Z" }
        Repeater {
            model: [7, 19, 30, 41, 52]
            Rectangle { required property real modelData; y: modelData; width: 4.4; height: 0.5; color: "#7f8790" }
        }
        Rectangle { x: 1.3; y: 31.5; width: 1.7; height: 9; radius: 0.5; color: "#d8321f" }
    }

    // The rockets of rockets.js. Letters, flags and rings of another colour:
    component Paint: Item {
        id: paint
        property var bands: []
        property var marks: []
        Repeater {
            model: paint.bands
            Tube { required property var modelData; y: modelData[0]; width: paint.width; height: modelData[1]; dark: modelData[2]; light: modelData[3] }
        }
        Repeater {
            model: paint.marks
            Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: modelData[4]; opacity: 0.85; antialiasing: true }
        }
    }

    component MadeFirst: Item {
        id: made
        required property var look
        width: look.wide
        height: look.first
        Shape {
            visible: made.look.fins === true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"; fillColor: "#8b939c"
                PathSvg { path: `M0.3 ${made.height - 6} L-1.8 ${made.height - 1.6} V${made.height} H0.3 Z M${made.width - 0.3} ${made.height - 6} L${made.width + 1.8} ${made.height - 1.6} V${made.height} H${made.width - 0.3} Z` }
            }
        }
        Rectangle { x: 0.5; y: parent.height - 1.4; width: parent.width - 1; height: 1.4; color: "#23282e"; antialiasing: true }
        Tube { width: parent.width; height: parent.height - 1; dark: made.look.paint?.[0] ?? "#a4abb3"; light: made.look.paint?.[1] ?? "#ffffff" }
        Paint { width: parent.width; height: parent.height - 1; clip: true; bands: made.look.bands; marks: made.look.marks }
    }

    // The upper stage with the fairing, and the escape tower of a crew
    component MadeUpper: Item {
        id: top
        required property var look
        readonly property real tower: look.tower ?? 0
        readonly property real wide: look.fairing[0]
        readonly property real tip: tower + look.fairing[2]
        readonly property real under: tower + look.fairing[1]
        // Below the fairing it gets narrower
        readonly property real narrow: 0.8 * (wide - width)
        width: look.wide
        height: look.upper
        Tube { y: top.under; width: parent.width; height: parent.height - y }
        // Counted from the end of the fairing
        Paint { y: top.under + top.narrow; width: parent.width; height: parent.height - y; clip: true; bands: top.look.upperBands ?? [] }
        Outline {
            x: (top.width - top.wide) / 2
            width: top.wide; height: top.height
            path: {
                const w = top.wide, n = top.tip - top.tower, y = top.tower, side = (w - top.width) / 2;
                return `M${side} ${top.under + top.narrow} L0 ${top.under} V${top.tip} C0 ${y + 0.45 * n} ${0.25 * w} ${y + 0.1 * n} ${w / 2} ${y} C${0.75 * w} ${y + 0.1 * n} ${w} ${y + 0.45 * n} ${w} ${top.tip} V${top.under} L${w - side} ${top.under + top.narrow} Z`;
            }
        }
        Rectangle { x: (top.width - top.wide) / 2; y: top.under - 0.4; width: top.wide; height: 0.4; color: "#8b939c" }
        Paint { x: (top.width - top.wide) / 2; width: top.wide; height: top.under; marks: top.look.upperMarks ?? [] }
        Outline {
            visible: top.tower > 0
            x: top.width / 2 - 1.3; width: 2.6; height: top.tower + 1.5
            path: `M0.7 ${top.tower + 1.5} L0.95 5.4 L0.3 4.4 H0.8 V1.2 L1.3 0 L1.8 1.2 V4.4 H2.3 L1.65 5.4 L1.9 ${top.tower + 1.5} Z`
        }
    }

    component MadeSide: Item {
        id: strap
        required property var look
        // On which side of the rocket it is: -1, 1, or 0 for one that flies alone
        property int facing: 0
        readonly property real tip: look.sides.size[2]
        width: look.sides.size[0]
        height: look.sides.size[1]
        Shape {
            visible: strap.look.sides.fins === true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"; fillColor: "#8b939c"
                PathSvg { path: (strap.facing > 0 ? "" : `M0.3 ${strap.height - 5} L-1.5 ${strap.height - 1.4} V${strap.height} H0.3 Z `) + (strap.facing < 0 ? "" : `M${strap.width - 0.3} ${strap.height - 5} L${strap.width + 1.5} ${strap.height - 1.4} V${strap.height} H${strap.width - 0.3} Z`) }
            }
        }
        Rectangle { x: 0.4; y: parent.height - 1; width: parent.width - 0.8; height: 1; color: "#23282e"; antialiasing: true }
        Outline {
            width: strap.width; height: strap.height
            path: `M0 ${strap.tip} C0 ${0.6 * strap.tip} ${0.3 * strap.width} ${0.15 * strap.tip} ${strap.width / 2} 0 C${0.7 * strap.width} ${0.15 * strap.tip} ${strap.width} ${0.6 * strap.tip} ${strap.width} ${strap.tip} V${strap.height - 0.7} H0 Z`
        }
        Paint { width: parent.width; height: parent.height - 0.7; clip: true; bands: strap.look.sides.bands }
    }
}
