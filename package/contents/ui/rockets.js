// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Rockets that only take off: Long March, Ariane 6, H3 and LVM3. Their parts are drawn by Parts.Made...
// from these numbers, in the units of Parts.qml: 1.19 units are one metre, and those of 3.35 m are a tenth
// thicker, like Falcon.
//
//   first, upper    heights of the first stage and of the rest
//   wide, fairing   width of the stages, and [width, height, height of its tip] of the fairing
//   escape          height of what the escape tower pulls off, with the tower itself on the top
//   bands           [from the top, height, dark, light] around the first stage, upperBands around the second one
//   marks           [across, from the top, width, height, colour]: letters and flags, too small to read;
//                   upperMarks are those on the fairing
//   sides           the side boosters: [width, height, height of the tip], from the middle of the rocket, bands,
//                   solid = a bright flame and thick smoke
//   fuel            "kerosene", "hydrogen" or "toxic" of the old Long Marches, with its orange smoke
//   lateCore        the first stage is lit only when the side boosters burn out
//   inland          the launch site is far from the sea
//   power, groundAt an explosion on the pad, as in Rocket.qml
const RED = "#d8321f", BLUE = "#2c4f9e", GREY = ["#7f8790", "#c6ccd2"], DARK = ["#23282e", "#525b64"], ORANGE = ["#a8621c", "#eab05a"];
const flag = (across, down) => [across, down, 1.5, 1.1, RED];

const LOOKS = {
    // 2C, 2D, 4B and 4C
    marchOld: {
        first: 33, upper: 21, wide: 4.5, fairing: [4.9, 10, 5], fins: true, inland: true, fuel: "toxic", power: 0.6, groundAt: 0.9,
        bands: [[0, 2.6, ...GREY], [13, 0.6, ...DARK]], marks: [[1.8, 15, 0.9, 9, BLUE]], upperBands: [[7, 0.6, ...DARK]], upperMarks: [flag(1.7, 6.6)]
    },
    // 2F with a crew
    marchCrew: {
        first: 33, upper: 41, wide: 4.5, fairing: [5.2, 17, 4.6], tower: 9.5, escape: 21, inland: true, fuel: "toxic", power: 0.75, groundAt: 0.8,
        bands: [[0, 2.4, ...GREY]], marks: [[1.8, 4, 0.9, 8, BLUE]], upperBands: [[7, 0.6, ...DARK]], upperMarks: [flag(1.8, 19)],
        sides: { size: [2.9, 19, 4], beside: 3.8, fins: true, bands: [[4, 0.7, ...DARK]] }
    },
    // 3B and 3C
    marchTall: {
        first: 33, upper: 34, wide: 4.5, fairing: [5.3, 12, 5.4], inland: true, fuel: "toxic", power: 0.75, groundAt: 0.8, lightUpper: true,
        bands: [[0, 2.4, ...GREY]], marks: [[1.8, 4, 0.9, 8, BLUE]], upperBands: [[9.6, 1.8, ...GREY]], upperMarks: [flag(1.9, 7)],
        sides: { size: [2.9, 20, 4], beside: 3.8, fins: true, bands: [[4, 0.7, ...DARK]] }
    },
    marchBig: {
        first: 40, upper: 28, wide: 6, fairing: [6.3, 16, 7], fuel: "hydrogen", power: 1, groundAt: 0.6, lightUpper: true,
        bands: [[0, 0.6, ...GREY], [35, 5, ...GREY]], marks: [[2.4, 2.5, 1.2, 9, BLUE]], upperMarks: [flag(2.3, 8.5)],
        sides: { size: [4.2, 34, 7], beside: 5.2, bands: [[31, 3, ...GREY]] }
    },
    marchSix: {
        first: 37, upper: 23, wide: 4.5, fairing: [5.2, 13, 5.2], inland: true, fuel: "kerosene", power: 0.7, groundAt: 0.8,
        bands: [[0, 2.6, ...GREY], [30, 0.6, ...DARK]], marks: [[1.8, 5, 0.9, 8, BLUE]], upperBands: [[2, 3, ...GREY]], upperMarks: [flag(1.8, 6.6)],
        sides: { size: [2.6, 18, 3.6], beside: 3.7, solid: true, bands: [[3.6, 0.6, ...DARK], [16, 2, ...GREY]] }
    },
    // 7 and 7A
    marchSeven: {
        first: 36, upper: 35, wide: 4.5, fairing: [5.2, 13, 5.4], fuel: "kerosene", power: 0.8, groundAt: 0.8,
        bands: [[0, 0.6, ...DARK]], marks: [[1.8, 2, 0.9, 5, BLUE]], upperBands: [[10, 0.6, ...DARK]], upperMarks: [flag(1.9, 7)],
        sides: { size: [2.9, 32, 5], beside: 3.8, bands: [[30, 2, ...GREY]] }
    },
    // 8 and 8A
    marchEight: {
        first: 34, upper: 26, wide: 4.5, fairing: [6.3, 15, 7.4], fuel: "kerosene", power: 0.75, groundAt: 0.8, lightUpper: true,
        bands: [[0, 0.6, ...GREY]], marks: [[1.8, 7, 0.9, 7, BLUE]], upperMarks: [flag(2.4, 9)],
        sides: { size: [2.9, 30, 5], beside: 3.8, bands: [[28, 2, ...GREY]] }
    },
    // 12, and the others with one smooth stage
    marchNew: {
        first: 47, upper: 27, wide: 4.9, fairing: [6.3, 15, 7], fuel: "kerosene", power: 0.75, groundAt: 0.8,
        bands: [[0, 3, ...GREY], [6, 0.6, ...DARK]], marks: [[1.9, 9, 1, 11, BLUE], [1.9, 27, 1, 2, RED]], upperBands: [[3, 2.4, ...DARK]], upperMarks: [flag(2.4, 8)]
    },
    ariane: {
        first: 43, upper: 31, wide: 6.4, fairing: [6.4, 22, 9], fuel: "hydrogen", power: 0.95, groundAt: 0.6, lightUpper: true,
        bands: [[0, 5, ...GREY], [38, 4, ...GREY]], marks: [[3.8, 9, 1.2, 1.2, BLUE]], upperMarks: [[2.4, 9, 1.4, 4, BLUE]],
        sides: { size: [4, 21, 5.5], beside: 5.3, solid: true, bands: [[5.5, 0.5, ...GREY], [18.5, 2.5, ...GREY]] }
    },
    // H3-30 has no side boosters
    h3Plain: {
        first: 46, upper: 22, wide: 6.2, fairing: [6.2, 14, 7], fuel: "hydrogen", power: 0.8, groundAt: 0.7, lightUpper: true, paint: ORANGE,
        bands: [[0, 3.4, "#a4abb3", "#ffffff"], [42, 4, "#a4abb3", "#ffffff"]], marks: [[2.4, 8, 1.3, 12, "#33291c"]], upperBands: [[1.2, 5.6, ...ORANGE]], upperMarks: [[2.5, 8.6, 1.2, 1.2, RED]]
    },
    h3Solid: {
        first: 46, upper: 22, wide: 6.2, fairing: [6.2, 14, 7], fuel: "hydrogen", power: 0.95, groundAt: 0.6, lightUpper: true, paint: ORANGE,
        bands: [[0, 3.4, "#a4abb3", "#ffffff"], [42, 4, "#a4abb3", "#ffffff"]], marks: [[2.4, 8, 1.3, 12, "#33291c"]], upperBands: [[1.2, 5.6, ...ORANGE]], upperMarks: [[2.5, 8.6, 1.2, 1.2, RED]],
        sides: { size: [3.1, 18, 4], beside: 4.8, solid: true, bands: [[16, 2, ...GREY]] }
    },
    lvm: {
        first: 29, upper: 23, wide: 4.9, fairing: [6, 13, 7], fuel: "toxic", power: 0.85, groundAt: 0.6, lightUpper: true, lateCore: true,
        bands: [[0, 2.6, ...GREY], [25, 4, ...GREY]], marks: [], upperBands: [[6, 0.6, ...DARK]], upperMarks: [[2.2, 7.4, 1.6, 0.5, "#f08a24"], [2.2, 8.4, 1.6, 0.5, "#2f8f4a"]],
        sides: { size: [3.9, 31, 5], beside: 4.6, solid: true, bands: [[8, 0.5, ...GREY], [15, 0.5, ...GREY], [22, 0.5, ...GREY], [28.5, 2.5, ...GREY]] }
    }
};

const NAMES = Object.keys(LOOKS);

function look(rocket) {
    return LOOKS[rocket] ?? null;
}

// How far the rocket reaches from its middle to the side
function reach(look) {
    return Math.max(look.fairing[0] / 2, look.sides ? look.sides.beside + look.sides.size[0] / 2 : 0);
}

// The arms of the launch tower, above the side boosters: [height, length]
function arms(look, gap) {
    const tall = look.first + look.upper;
    return [0.66, 0.86].map(part => [part * tall + 5, reach(look) + gap - look.wide / 2]);
}
