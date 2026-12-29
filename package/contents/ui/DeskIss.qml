/*
 * The ISS flies over the desktop as over the sky: from one side to the other along an arc, as high as the
 * real pass is, and larger when it is near.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick

Item {
    id: sky

    // Part of the pass that is over, and its highest point in degrees
    property real position: 0
    property real maxElevation: 60
    property bool bright: true
    property real size: 1
    // What a panel covers at the bottom of the screen
    property real covered: 0

    clip: true

    function heightAt(x) {
        const top = Math.sin(maxElevation * Math.PI / 180);
        return (height - covered) * (0.86 - 0.7 * top * Math.sin(Math.PI * Math.max(0, Math.min(1, x))) ** 0.8);
    }
    readonly property real near: Math.sin(maxElevation * Math.PI / 180) * Math.sin(Math.PI * Math.max(0, Math.min(1, position)))

    Iss {
        id: iss
        width: Math.min(sky.width, sky.height) * 0.075 * sky.size * (0.5 + 0.5 * sky.near)
        height: width * 0.64
        // From the west to the east, so to the right, as in the panel
        x: sky.position * (sky.width + 2 * width) - 1.5 * width
        y: sky.heightAt(sky.position) - height / 2
        rotation: 90 + Math.atan2(sky.heightAt(sky.position + 0.01) - sky.heightAt(sky.position - 0.01), 0.02 * sky.width) * 180 / Math.PI
        bright: sky.bright
    }
}
