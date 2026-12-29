// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// The whole flight of a Falcon 9 over the desktop, squeezed into about a minute. The database has no
// telemetry, so the way is calculated: up with a gravity turn, then a free fall with the burns of the
// first stage, back to the land or on to the drone ship. In units of the scene and seconds, h is up.

const LIFTOFF = 5;
const CUTOFF = 22;
const PARTING = 23;
// Boostback burn, landing burn and the height of the deck of the drone ship
const TURNED = 3.2;
const TURNED_END = 10;
const LANDING = 5.2;
const DECK = 22;
const GRAVITY = 22;
const STEP = 1 / 120;
const RAD = Math.PI / 180;

// 0 before a, 1 after b, smooth between
function ramp(a, b, t) {
    const x = Math.max(0, Math.min(1, (t - a) / (b - a)));
    return x * x * (3 - 2 * x);
}

// The scene is width × height units. Everything that depends on the size of the screen is in here.
function plan(toShip, width, height) {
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

    // The upper stage goes on, flatter and faster
    let ux = x, uh = h, uv = v + 4;
    for (let a = 0; a < 14; a += STEP) {
        if (a > 1.1) {
            uv += 60 * STEP;
        }
        const ut = turn + 24 * ramp(1, 8, a);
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
    const back = (home - x - across * (TURNED + TURNED_END) / 2)
        / ((TURNED_END - TURNED) / 2 + brake - PARTING - TURNED_END + LANDING / 2);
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
            u = a < TURNED ? across : a < TURNED_END ? across + (back - across) * (a - TURNED) / (TURNED_END - TURNED) : back;
            const k = ramp(TURNED_END + 0.6, TURNED_END + 7, a);
            const lean = Math.min(20, Math.atan2(-u, Math.max(1, down)) / RAD);
            angle = (turn + (-80 - turn) * ramp(1, 4.6, a)) * (1 - k) + lean * k;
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

    // When the puffs of the trail are born: one for every 9 units of the way
    const trail = [];
    let way = 9;
    for (let i = 1; i < CUTOFF / STEP; ++i) {
        way += Math.hypot(first[i].x - first[i - 1].x, first[i].h - first[i - 1].h);
        if (way >= 9 && first[i].h > 0) {
            trail.push(i * STEP);
            way = 0;
        }
    }

    const at = (list, t) => list[Math.max(0, Math.min(list.length - 1, Math.round(t / STEP)))];
    const middle = width / 2 - 30;
    return {
        pad: pad,
        zone: zone,
        deck: floor,
        trail: trail,
        entry: entry,
        brake: brake,
        touch: brake + LANDING,
        turned: toShip ? Infinity : PARTING + TURNED,
        turnedEnd: toShip ? Infinity : PARTING + TURNED_END,
        first: t => at(first, t),
        second: t => at(second, t - PARTING),
        // Stands still near the ground; higher up it keeps the first stage in the middle, so the pad
        // goes out of the picture and the landing place comes into it
        camera: t => {
            const p = at(first, t);
            const base = toShip && t > PARTING ? zone - width / 2 - 50 : 0;
            return {
                x: base + (p.x - middle - base) * ramp(250, 1500, p.h),
                y: 110 * Math.log(1 + Math.exp((p.h - 0.36 * height) / 110))
            };
        }
    };
}
