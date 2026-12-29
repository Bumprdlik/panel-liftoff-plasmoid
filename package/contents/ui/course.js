// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// The whole flight of a Falcon 9 or Falcon Heavy over the desktop, squeezed into about a minute. The database has no
// telemetry, so the way is calculated: up with a gravity turn, then a free fall with the burns of the
// first stage, back to the land or on to the drone ship. The way up is also in shaders/bits.vert. In units of the scene and seconds, h is up.

const LIFTOFF = 5;
const CUTOFF = 22;
const PARTING = 23;
// Boostback burn, landing burn and the height of the deck of the drone ship
const TURNED = 3.2;
const TURNED_END = 10;
const LANDING = 5.2;
const DECK = 22;
const GRAVITY = 22;
// Falcon Heavy: from its middle to a side booster, how long the core pushes on without them, and how much
// later the second one lands
const BESIDE = 14;
const ALONE = 6;
const LATER = 0.7;
const STEP = 1 / 120;
const RAD = Math.PI / 180;

// 0 before a, 1 after b, smooth between
function ramp(a, b, t) {
    const x = Math.max(0, Math.min(1, (t - a) / (b - a)));
    return x * x * (3 - 2 * x);
}

// The scene is width × height units. Everything that depends on the size of the screen is in here.
// For Falcon Heavy "first" is the middle between the side boosters.
function plan(toShip, width, height, heavy = false, returning = true) {
    // Two boosters need more room before they can turn around
    const turned = TURNED + (heavy ? 0.6 : 0);
    const turnedEnd = TURNED_END + (heavy ? 0.6 : 0);
    // From the middle to the landing places of the side boosters
    const spread = !heavy ? 0 : toShip ? 160 : 118;
    const pad = width / 2 - 160;
    const first = [];
    const second = [];
    let x = pad, h = 0, v = 0, turn = 0;
    for (let t = 0; t < PARTING; t += STEP) {
        const a = Math.max(0, t - LIFTOFF);
        v = t > CUTOFF ? v - 6 * STEP : 9 * a + 1.05 * a * a;
        turn = 58 * ramp(3, 17, a);
        x += v * Math.sin(turn * RAD) * STEP;
        h += v * Math.cos(turn * RAD) * STEP;
        first.push({ x: x, h: h, turn: turn });
    }
    const across = v * Math.sin(turn * RAD);

    // The core of Falcon Heavy goes on with the upper stage, then it only flies on
    const core = [];
    let ux = x, uh = h, uv = v + 4, ut0 = turn;
    if (heavy) {
        let cv = v, ct = turn;
        for (let a = 0; a < ALONE + 9; a += STEP) {
            if (a < ALONE - 0.4) {
                cv += 48 * STEP;
                ct = turn + 14 * ramp(0.5, ALONE, a);
            }
            core.push({ x: ux, h: uh, turn: ct + 16 * ramp(ALONE + 2, ALONE + 9, a) });
            ux += cv * Math.sin(ct * RAD) * STEP;
            uh += (cv * Math.cos(ct * RAD) - GRAVITY * Math.max(0, a - ALONE)) * STEP;
        }
        const parted = core[Math.round(ALONE / STEP)];
        ux = parted.x;
        uh = parted.h;
        uv = cv + 22;
        ut0 = ct;
    }
    const partedAt = PARTING + (heavy ? ALONE : 0);

    // The upper stage goes on, flatter and faster
    for (let a = 0; a < 14; a += STEP) {
        if (a > 1.1) {
            uv += 60 * STEP;
        }
        const ut = ut0 + (heavy ? 12 : 24) * ramp(1, 8, a);
        ux += uv * Math.sin(ut * RAD) * STEP;
        uh += uv * Math.cos(ut * RAD) * STEP;
        second.push({ x: ux, h: uh, turn: ut, age: a });
    }

    // The height of the first stage until the landing burn, which is a parabola that ends at zero speed
    const floor = toShip ? DECK : 0;
    const fall = [];
    let vy = v * Math.cos(turn * RAD) - 3, entry = 0;
    while (vy >= 0 || h - floor > -vy * LANDING / 2) {
        const t = PARTING + fall.length * STEP;
        if (!entry && vy < 0 && h < 2300) {
            entry = t;
        }
        vy += (entry && t < entry + 2.6 ? 52 : -GRAVITY * (1 - ramp(2600, 900, h) * (vy / 215) ** 2)) * STEP;
        h += vy * STEP;
        fall.push([h, vy]);
    }
    const brake = PARTING + fall.length * STEP;

    // The speed after the boostback burn that brings it exactly above the landing zone
    const home = pad - 400;
    const back = (home - x - across * (turned + turnedEnd) / 2)
        / ((turnedEnd - turned) / 2 + brake - PARTING - turnedEnd + LANDING / 2);
    let u = across;
    for (let i = 0; i < fall.length; ++i) {
        const a = i * STEP;
        const down = -fall[i][1];
        let angle;
        if (toShip) {
            // No way back: only the entry burn and the air slow it down; the engines go first
            const t = PARTING + a;
            u -= ((entry && t > entry && t < entry + 2.6 ? 48 : 0) + 0.0011 * u * u * ramp(2400, 900, fall[i][0])) * STEP;
            const k = ramp(8, 20, a);
            const lean = -Math.min(62, Math.atan2(u, Math.max(60, down)) / RAD);
            angle = (turn + (-72 - turn) * ramp(1.2, 8, a)) * (1 - k) + lean * k;
        } else {
            u = a < turned ? across : a < turnedEnd ? across + (back - across) * (a - turned) / (turnedEnd - turned) : back;
            const k = ramp(turnedEnd + 0.6, turnedEnd + 7, a);
            const lean = Math.min(20, Math.atan2(-u, Math.max(1, down)) / RAD);
            angle = (turn + (-80 - turn) * ramp(turned - 2.2, turned + 1.4, a)) * (1 - k) + lean * k;
        }
        x += u * STEP;
        first.push({ x: x, h: fall[i][0], turn: angle });
    }
    const zone = toShip ? x + u * LANDING / 2 : home;
    const top = h - floor;
    const leaning = first[first.length - 1].turn;
    for (let a = 0; a < LANDING; a += STEP) {
        const left = 1 - a / LANDING;
        first.push({
            x: x + u * (a - a * a / LANDING / 2),
            h: floor + top * left * left,
            // It leans a little to the other side to stop
            turn: leaning * (1 - ramp(0, 2.2, a)) + (toShip ? 4 : -4) * ramp(1.2, 2.2, a) * (1 - ramp(2.4, 3.9, a))
        });
    }
    first.push({ x: zone, h: floor, turn: 0 });

    const at = (list, t) => list[Math.max(0, Math.min(list.length - 1, Math.round(t / STEP)))];
    const middle = width / 2 - 30;
    // The side boosters move apart across their way, and come down next to each other
    const late = (t, side) => side > 0 ? LATER * ramp(PARTING + 11, PARTING + 20, t) : 0;
    const tilt = turn * RAD;
    const beside = (t, side) => {
        const p = at(first, t - late(t, side));
        if (side === 0) {
            return p;
        }
        if (t < PARTING) {
            return { x: p.x + side * BESIDE * Math.cos(p.turn * RAD), h: p.h - side * BESIDE * Math.sin(p.turn * RAD), turn: p.turn };
        }
        const a = t - PARTING;
        const off = side * (BESIDE + 104 * ramp(-0.6, 2.8, a));
        const k = ramp(11, 20, a);
        return {
            x: p.x + off * Math.cos(tilt) * (1 - k) + side * spread * k,
            h: p.h - off * Math.sin(tilt) * (1 - k),
            turn: p.turn + side * 7 * ramp(0, 1.2, a) * (1 - ramp(1.6, 4, a))
        };
    };
    // With nothing to land the camera stays with the core
    const watched = t => heavy && !returning && t >= PARTING ? at(core, t - PARTING) : at(first, t - late(t, 1) * (heavy ? 0.5 : 0));
    return {
        pad: pad,
        zone: zone,
        deck: floor,
        entry: entry,
        brake: brake,
        touch: brake + LANDING,
        turned: toShip ? Infinity : PARTING + turned,
        turnedEnd: toShip ? Infinity : PARTING + turnedEnd,
        partedAt: partedAt,
        // The stages that land: which side they are on, where they land and how much later
        landing: (heavy ? [-1, 1] : [0]).map(side => ({ side: side, zone: zone + side * spread, late: late(Infinity, side) })),
        late: late,
        first: beside,
        // How hard a stage is being turned, in degrees per second squared; clockwise is above 0
        twist: (t, side) => t < PARTING ? 0
            : (beside(t + 0.2, side).turn - 2 * beside(t, side).turn + beside(Math.max(PARTING, t - 0.2), side).turn) / 0.04,
        core: t => t < PARTING ? at(first, t) : at(core, t - PARTING),
        watched: watched,
        second: t => at(second, t - partedAt),
        // Stands still near the ground; higher up it keeps the first stage in the middle, so the pad
        // goes out of the picture and the landing place comes into it
        camera: t => {
            const p = watched(t);
            // Both landing places of Falcon Heavy have to fit in on a narrow screen
            const base = t <= PARTING ? 0 : toShip ? zone - width / 2 - 50 : Math.min(0, home - spread - 120);
            return {
                x: base + (p.x - middle - base) * ramp(250, 1500, p.h),
                y: 110 * Math.log(1 + Math.exp((p.h - 0.36 * height) / 110))
            };
        }
    };
}
