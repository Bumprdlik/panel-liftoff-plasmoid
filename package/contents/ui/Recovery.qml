/*
 * The first stage of Electron comes down on a parachute, and a helicopter picks it up in the air like
 * in May 2022: "Heli" carries it away, "Drop" has to let it go again, "Splash" is without a helicopter.
 * Everything is a function of the time t; the origin is on the surface of the sea, up is negative.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Shapes

Item {
    id: recovery

    property string act
    property real t: 0
    // The height it falls from, and the distance to the edge of the panel
    property real from: 300
    property real edge: 60

    readonly property bool heli: act !== "electronSplash"
    readonly property bool dropped: act === "electronDrop"
    readonly property real catchAt: 11.5
    readonly property real dropAt: dropped ? 16.5 : Infinity
    // Under the parachute it sinks steadily, so that it would touch the sea at 18 s
    readonly property real sinking: 9
    readonly property real caughtHeight: sinking * (18 - catchAt)
    readonly property real carried: caughtHeight + 14
    readonly property real splashAt: dropped ? dropAt + carried / 30 + 0.66 : heli ? Infinity : 18
    // Length from the bottom of the stage to the small parachute that the hook takes
    readonly property real stack: 41

    function ramp(a, b) {
        const x = Math.max(0, Math.min(1, (t - a) / (b - a)));
        return x * x * (3 - 2 * x);
    }
    function heightAt(time) {
        const falling = Math.max(0, from - 18 * sinking) * Math.pow(1 - Math.min(1, time / 5.5), 2);
        return sinking * (18 - time) + falling;
    }
    readonly property bool held: heli && t >= catchAt && t < dropAt
    // The bottom of the stage above the sea
    readonly property real height0: {
        if (!heli || t < catchAt) {
            return Math.max(0, heightAt(t));
        }
        if (t < dropAt) {
            // The weight pulls the helicopter down a little before it climbs
            const s = t - catchAt;
            return caughtHeight - sinking * s * Math.exp(-1.6 * s) + 14 * ramp(catchAt + 1, catchAt + 4.5);
        }
        const s = t - dropAt;
        return Math.max(0, carried - 30 * (s - (1 - Math.exp(-1.5 * s)) / 1.5));
    }
    readonly property real wet: Math.max(0, t - splashAt)
    // Away with the stage, or alone after it has been dropped
    readonly property real away: dropped ? ramp(19.5, 25) : ramp(17, 24)
    readonly property real copterX: (edge + 16) * (away - 1 + ramp(4.5, 11))
    // The rope trails behind and swings after the catch
    readonly property real swing: 16 * (1 - ramp(7.5, 11.2)) + 14 * ramp(17, 19) * (held ? 1 : 0)
        + (t > catchAt ? 7 * Math.sin((t - catchAt) * 2.4) * Math.exp(-(t - catchAt) / 3) : 0)
    readonly property real rope: 24
    readonly property real hookHeight: (t < dropAt ? (t < catchAt ? caughtHeight + 16 * (1 - ramp(5, 11)) : height0) : carried) + stack
    readonly property real copterHeight: hookHeight + rope + 16 * (dropped ? away : ramp(17, 24))
    readonly property real lean: swing * Math.PI / 180

    // The parachute with the stage, hung by its top
    Item {
        id: load
        x: recovery.held ? recovery.copterX - recovery.rope * Math.sin(recovery.lean) : 0
        y: recovery.held ? -recovery.copterHeight + recovery.rope * Math.cos(recovery.lean) : -recovery.height0 - recovery.stack
        rotation: recovery.held ? 0.8 * recovery.swing : 3.5 * Math.sin(recovery.t * 1.3) * (recovery.wet > 0 ? 0 : 1)
        transformOrigin: Item.TopLeft

        // First only the small one, then the big one, which collapses when the hook takes it
        readonly property real open: recovery.ramp(3.2, 5.2) * (recovery.heli ? 1 - 0.86 * recovery.ramp(recovery.catchAt, recovery.catchAt + 0.7) : 1)
            + (recovery.dropped ? 0.5 * recovery.ramp(recovery.dropAt + 0.3, recovery.dropAt + 1.6) : 0)
        Item {
            opacity: recovery.ramp(1.2, 1.8) * (1 - Math.min(1, recovery.wet / 1.6))
            visible: opacity > 0
            transform: Scale { origin.y: 41; yScale: 1 - 0.75 * Math.min(1, recovery.wet / 1.6) }
            Rectangle { x: -0.2; y: 1; width: 0.4; height: 40 - 14.4; color: "#c9ced4"; antialiasing: true }
            Rectangle { x: -1.7; y: -0.6; width: 3.4; height: 1.9; radius: 0.95; color: "#f08a3c"; antialiasing: true }
            Shape {
                y: 5
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { xScale: Math.max(0.08, load.open) }
                ShapePath {
                    strokeColor: "#b8c0c8"; strokeWidth: 0.3; fillColor: "transparent"
                    PathSvg { path: "M-9 8 L0 21.6 L9 8 M-4.5 8.6 L0 21.6 L4.5 8.6" }
                }
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#f4f1ec"
                    PathSvg { path: "M-9 8 C-9 2.6 -5 0 0 0 C5 0 9 2.6 9 8 Q6.8 6.9 4.5 8.6 Q2.2 7.2 0 8.8 Q-2.2 7.2 -4.5 8.6 Q-6.8 6.9 -9 8 Z" }
                }
                ShapePath {
                    strokeColor: "transparent"; fillColor: "#ee7f33"
                    PathSvg { path: "M-9 8 C-9 2.6 -5 0 0 0 C-3 1.4 -4.5 4.6 -4.5 8.6 Q-6.8 6.9 -9 8 Z M0 0 C1.8 1.6 2.2 4.6 2.2 7.9 Q1.1 7.8 0 8.8 Q-1.1 7.8 -2.2 7.9 C-2.2 4.6 -1.8 1.6 0 0 Z M0 0 C5 0 9 2.6 9 8 Q6.8 6.9 4.5 8.6 C4.5 4.6 3 1.4 0 0 Z" }
                }
            }
        }
        // In the water the stage falls over and floats
        Parts.ElectronFirst {
            x: -width / 2
            y: 41 - height + 5.2 * Math.min(1, recovery.wet / 0.9) + 0.7 * Math.sin(recovery.t * 2.1) * Math.min(1, recovery.wet)
                + 5 * Math.sin(Math.PI * Math.min(1, recovery.wet / 0.9))
            // Engines first, so it is not yet upright high above
            rotation: 84 * (1 - Math.pow(1 - Math.min(1, recovery.wet / 2), 2)) + 25 * (1 - recovery.ramp(1.5, 4)) + (recovery.wet > 2 ? 2 * Math.sin(recovery.t * 1.7) : 0)
        }
    }

    // The helicopter with its long rope
    Item {
        visible: recovery.heli && recovery.t > 4.5 && recovery.away < 1
        x: recovery.copterX
        y: -recovery.copterHeight
        Rectangle {
            x: -0.25; width: 0.5; height: recovery.rope
            color: "#d8cfb8"; antialiasing: true
            transformOrigin: Item.Top
            rotation: recovery.swing
            // The hook
            Rectangle { x: -0.7; y: parent.height - 0.8; width: 1.9; height: 1.6; radius: 0.8; color: "#e2b13c"; antialiasing: true }
        }
        Shape {
            id: body
            x: -12; y: -7.4
            preferredRendererType: Shape.CurveRenderer
            transformOrigin: Item.TopLeft
            transform: Rotation { origin.x: 12; origin.y: 5; angle: 7 * (1 - recovery.ramp(8, 11)) + 8 * recovery.ramp(17.5, 20) }
            // Wheels
            ShapePath {
                strokeColor: "transparent"; fillColor: "#23282e"
                PathSvg { path: "M9.6 7.2 H11.4 V8.6 H9.6 Z M17.4 7.2 H19 V8.5 H17.4 Z" }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: "#1f5fa8"
                PathSvg { path: "M8 3 C10 1.6 15 1.6 17 2.5 C19.8 3.2 21.4 4.6 21.4 5.7 C21.4 6.9 19.7 7.5 17.5 7.5 H10.5 C9 7.5 8 6.1 6.5 5.4 L1 3.9 L-0.4 0 H1.5 L3.2 2.7 Z" }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: "#eef1f4"
                PathSvg { path: "M7.6 5.7 H21.4 C21.4 6.9 19.7 7.5 17.5 7.5 H10.5 C9.2 7.5 8.4 6.5 7.6 5.7 Z" }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: "#d23a2c"
                PathSvg { path: "M7 5.2 H21.2 V5.8 H7.8 Z" }
            }
            ShapePath {
                strokeColor: "transparent"; fillColor: "#1b2530"
                PathSvg { path: "M17.6 3.1 C19.2 3.6 20.6 4.3 21 5 H17.6 Z M10 3.6 H11.4 V4.7 H10 Z M12.2 3.6 H13.6 V4.7 H12.2 Z M14.4 3.6 H15.8 V4.7 H14.4 Z M11.4 0.2 H12.6 V2 H11.4 Z" }
            }
            // The blades run so fast that they are only a shadow with a glint
            Rectangle { x: 1.6; y: -0.4; width: 20.8; height: 0.9; radius: 0.45; color: "#59626c"; opacity: 0.55; antialiasing: true }
            Rectangle {
                readonly property real turn: Math.cos(recovery.t * 31)
                x: 12 - width / 2; y: -0.3
                width: 20.8 * Math.abs(turn); height: 0.7; color: "#2b3138"; antialiasing: true
            }
            Rectangle { x: -2.4; y: -1.8; width: 4.4; height: 4.4; radius: 2.2; color: "#59626c"; opacity: 0.4; antialiasing: true }
            Rectangle { x: -0.45; y: -1.8; width: 0.5; height: 4.4; color: "#2b3138"; rotation: recovery.t * 1300 % 360; antialiasing: true }
        }
    }
}
