// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library
.import "rockets.js" as Rockets

// The whole flight of a Falcon 9, Falcon Heavy, New Glenn, SLS, Electron, Starship or a rocket of rockets.js over the desktop, squeezed into about a minute; what flies up and what lands
// play separately, each when it really happens. The database has no telemetry, so the way is calculated: up with a gravity turn, then a free fall with the burns of the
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
// Never, but still a number that can be counted with
const NEVER = 1e9;
// Starship: the arms of the tower hold the booster and the ship this high above the ground
const HELD_BOOSTER = 126;
const HELD_SHIP = 202;
// Falcon Heavy: from its middle to a side booster, how long the core pushes on without them, and how much
// later the second one lands
const BESIDE = 14;
const ALONE = 6;
const LATER = 0.7;
// SLS: half of its core stage in units of Parts.qml, how long that goes on without the solid boosters, and how
// long Orion then waits for the engine of the upper stage
const HALF_SLS = 45.35;
const ALONE_SLS = 8;
const COASTS = 5.5;
// Electron, in units of Parts.qml: half of its first stage, how fast it sinks under the parachute and for how
// long, and when the helicopter takes it and lets it go. How its first stage leans when the parachute opens
const HALF_ELECTRON = 7.2;
const SINKING = 9;
const SINKS = 18;
const CAUGHT = 11.5;
const DROPPED = 16.5;
const LEANING = 25;
const STEP = 1 / 120;
const RAD = Math.PI / 180;

// 0 before a, 1 after b, smooth between
function ramp(a, b, t) {
    const x = Math.max(0, Math.min(1, (t - a) / (b - a)));
    return x * x * (3 - 2 * x);
}

// The height of Electron's first stage a seconds after the first parachute; at 0 s it falls faster by 2 / 5.5
// of what is above the steady sinking
function sink(from, a) {
    return SINKING * (SINKS - a) + Math.max(0, from - SINKS * SINKING) * Math.pow(1 - Math.min(1, a / 5.5), 2);
}

// The same with the helicopter that takes it, as the camera should see it
function carried(from, a, ending) {
    if (ending === "down" || a < CAUGHT) {
        return Math.max(0, sink(from, a));
    }
    const s = a - CAUGHT;
    const height = SINKING * (SINKS - CAUGHT - s * Math.exp(-1.6 * s)) + 14 * ramp(1, 4.5, s);
    return ending === "drop" ? height * (1 - ramp(DROPPED, DROPPED + 2.7, a)) : height;
}

const ACT = new RegExp("^(starship|booster|ship|falcon|heavy|glenn|sls|electron|" + Rockets.NAMES.join("|") + ")(\\w+)$");

// What an animation of the panel means here. "ending" is
//   "launch" = up and away, "rud" = lost on the pad, "break" = on the way up, "fail" = the upper stage after
//   the separation, "down" = it lands (Electron: on a parachute into the sea), "splash" = Falcon and New Glenn
//   in the water without a ship, "lost" = blows up where it lands, "heli" = a helicopter takes Electron,
//   "drop" = and has to let it go again.
function sceneOf(act) {
    const [, name, what] = ACT.exec(act) ?? ["", "falcon", "Launch"];
    const up = ["Launch", "Rud", "Break", "Fail"].includes(what);
    const rocket = { starship: "super", booster: "super", ship: "star" }[name] ?? name;
    return {
        rocket: rocket,
        up: up,
        // Where the first stage goes: Super Heavy and the side boosters of Falcon Heavy turn back
        toShip: up ? !["heavy", "super"].includes(rocket) : !["Land", "Catch", "Sides"].includes(what),
        ending: up ? what.toLowerCase() : what === "Loss" ? "lost" : what === "Heli" || what === "Drop" ? what.toLowerCase()
            : what === "Splash" && ["falcon", "glenn"].includes(rocket) ? "splash" : "down"
    };
}

// It touched the water, stands there for a moment and falls over
function topple(list, zone, half) {
    for (let a = STEP; a < 9; a += STEP) {
        const angle = 86 * ramp(0.7, 3.4, a);
        list.push({
            x: zone + half * Math.sin(angle * RAD),
            h: half * (Math.cos(angle * RAD) - 1) - 10 * ramp(0, 1.5, a) + 8 * ramp(2.4, 3.6, a) + 2 * Math.sin(1.7 * a) * ramp(3, 5, a),
            turn: angle
        });
    }
}

// Starship comes back from the orbit: a glowing belly, a fall on the belly, and the engines that swing it
// upright at the last moment. The same answers as from plan(), without the way up.
function glide(toSea, width, height, half, ending) {
    const BRAKE = 23, BURN = 4.4, SINK = 200;
    const zone = width / 2 - 60;
    const floor = toSea ? 0 : HELD_SHIP;
    const way = [];
    let x = 0, h = 0;
    for (let t = 0; t < BRAKE; t += STEP) {
        x += (540 * (1 - ramp(0, 15, t)) + 6) * STEP;
        h -= (45 + (SINK - 45) * ramp(3, 14, t)) * STEP;
        way.push({ x: x, h: h, turn: 32 + 54 * ramp(3, 15, t) + 2.5 * Math.sin(1.9 * t) * ramp(12, 15, t) });
    }
    const top = SINK * BURN / 2;
    for (const p of way) {
        p.x += zone - 52 - x;
        p.h += floor + top - h;
    }
    const lying = way[way.length - 1].turn;
    for (let a = 0; a < BURN; a += STEP) {
        way.push({
            x: zone - 52 * (1 - ramp(0, 3.6, a)) + 6 * a * (1 - ramp(0, 1, a)),
            h: floor + top * (1 - a / BURN) ** 2,
            turn: lying * (1 - ramp(0, 1.8, a)) - 5 * ramp(1.4, 2.1, a) * (1 - ramp(2.4, 3.9, a))
        });
    }
    way.push({ x: zone, h: floor, turn: 0 });
    if (toSea && ending !== "lost") {
        topple(way, zone, half);
    }
    const at = t => way[Math.max(0, Math.min(way.length - 1, Math.round(t / STEP)))];
    const nothing = () => ({ x: 0, h: 0, turn: 0, age: 0 });
    return {
        pad: zone, zone: zone, deck: 0,
        entry: NEVER, turned: NEVER, turnedEnd: NEVER, partedAt: NEVER,
        brake: BRAKE, touch: BRAKE + BURN,
        begin: 0, boom: ending === "lost" ? BRAKE + BURN - 0.05 : NEVER, wreck: () => ({ x: 0, h: 0 }),
        landing: [{ side: 0, zone: zone, late: 0 }],
        late: () => 0,
        first: at, watched: at, core: nothing, second: nothing,
        twist: t => t > BRAKE + BURN ? 0 : (at(t + 0.1).turn - 2 * at(t).turn + at(t - 0.1).turn) / 0.01,
        camera: t => ({
            x: (at(t).x - width / 2 + 30) * ramp(250, 1500, at(t).h),
            y: 110 * Math.log(1 + Math.exp((at(t).h - 0.36 * height) / 110))
        })
    };
}

// The scene is width × height units. Everything that depends on the size of the screen is in here.
// For Falcon Heavy "first" is the middle between the side boosters. The rest of the arguments is from sceneOf().
// "half" is half of the length of what lands. For Super Heavy "toShip" means into the sea.
function plan(rocket, toShip, width, height, half, ending) {
    if (rocket === "star") {
        return glide(toShip, width, height, half, ending);
    }
    const heavy = rocket === "heavy";
    const big = rocket === "super";
    const small = rocket === "electron";
    const sls = rocket === "sls";
    // Those of rockets.js never come back
    const look = Rockets.look(rocket);
    // Side boosters that only fall
    const solid = sls || !!look?.sides;
    // With side boosters, so there is a core that goes on without them
    const sided = heavy || solid;
    const alone = sls ? ALONE_SLS : ALONE;
    const besides = sls ? 7.3 * half / HALF_SLS : solid ? look.sides.beside * 2 * half / look.first : BESIDE;
    const up = ["launch", "rud", "break", "fail"].includes(ending);
    const splash = ending === "splash";
    const grain = half / HALF_ELECTRON;
    // Two boosters need more room before they can turn around
    const turned = TURNED + (heavy ? 0.6 : big ? -0.8 : 0);
    const turnedEnd = TURNED_END + (heavy ? 0.6 : big ? -0.8 : 0);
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
    if (sided) {
        let cv = v, ct = turn;
        for (let a = 0; a < alone + 9; a += STEP) {
            if (a < alone - 0.4) {
                cv += 48 * STEP;
                ct = turn + 14 * ramp(0.5, alone, a);
            }
            core.push({ x: ux, h: uh, turn: ct + 16 * ramp(alone + 2, alone + 9, a) });
            ux += cv * Math.sin(ct * RAD) * STEP;
            uh += (cv * Math.cos(ct * RAD) - GRAVITY * Math.max(0, a - alone)) * STEP;
        }
        const parted = core[Math.round(alone / STEP)];
        ux = parted.x;
        uh = parted.h;
        uv = cv + 22;
        ut0 = ct;
    }
    const partedAt = PARTING + (sided ? alone : 0);

    // The upper stage goes on, flatter and faster
    for (let a = 0; a < 16; a += STEP) {
        // Starship has its engines running before they part
        if (a > (big ? 0 : sls ? COASTS : 1.1)) {
            uv += 60 * STEP;
        }
        const ut = ut0 + (sided ? 12 : 24) * ramp(1, 8, a);
        ux += uv * Math.sin(ut * RAD) * STEP;
        uh += uv * Math.cos(ut * RAD) * STEP;
        second.push({ x: ux, h: uh, turn: ut, age: a });
    }

    // The height of the first stage until the landing burn, which is a parabola that ends at zero speed
    const deck = toShip && !big && !small && !splash ? DECK : 0;
    const floor = big && !toShip ? HELD_BOOSTER : deck;
    const fall = [];
    let vy = v * Math.cos(turn * RAD) - 3, entry = 0;
    // Electron has no engine for the landing, it falls until its speed fits to the parachute
    const falling = () => small ? h > grain * (SINKS * SINKING + (-vy / grain - SINKING) * 5.5 / 2) : h - floor > -vy * LANDING / 2;
    while (vy >= 0 || falling()) {
        const t = PARTING + fall.length * STEP;
        // Super Heavy is strong enough without the entry burn
        if (!entry && !big && !small && !solid && !look && vy < 0 && h < 2300) {
            entry = t;
        }
        vy += (entry && t < entry + 2.6 ? 52 : -GRAVITY * (1 - ramp(2600, 900, h) * (vy / 215) ** 2)) * STEP;
        h += vy * STEP;
        fall.push([h, vy]);
    }
    const brake = PARTING + fall.length * STEP;

    // The speed after the boostback burn that brings it exactly above the landing zone
    const home = big ? pad : pad - 400;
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
            if (solid) {
                angle = turn;
            } else if (look) {
                angle = turn + 5 * a;
            } else if (small) {
                // Nobody turns the one that is not coming back
                const last = ramp(brake - PARTING - 5, brake - PARTING - 0.5, a);
                angle = up ? turn + 5 * a : angle * (1 - last) - LEANING * last;
            }
        } else {
            u = a < turned ? across : a < turnedEnd ? across + (back - across) * (a - turned) / (turnedEnd - turned) : back;
            const k = ramp(turnedEnd + 0.6, turnedEnd + 7, a);
            const lean = Math.min(20, Math.atan2(-u, Math.max(1, down)) / RAD);
            angle = (turn + (-80 - turn) * ramp(turned - 2.2, turned + 1.4, a)) * (1 - k) + lean * k;
        }
        x += u * STEP;
        first.push({ x: x, h: fall[i][0], turn: angle });
    }
    const zone = small ? x + 2 * u : toShip ? x + u * LANDING / 2 : home;
    const top = h - floor;
    const leaning = first[first.length - 1].turn;
    for (let a = 0; small && a < 27; a += STEP) {
        first.push({
            x: zone - 2 * u * (1 - Math.min(1, a / 4)) ** 2,
            h: grain * carried(h / grain, a, ending),
            turn: -LEANING * (1 - ramp(1.5, 4, a))
        });
    }
    for (let a = 0; !small && a < LANDING; a += STEP) {
        const left = 1 - a / LANDING;
        first.push({
            x: x + u * (a - a * a / LANDING / 2),
            h: floor + top * left * left,
            // It leans a little to the other side to stop
            turn: leaning * (1 - ramp(0, 2.2, a)) + (toShip ? 4 : -4) * ramp(1.2, 2.2, a) * (1 - ramp(2.4, 3.9, a))
        });
    }
    if (!small) {
        first.push({ x: zone, h: floor, turn: 0 });
    }
    if (splash || (big && toShip && ending === "down")) {
        topple(first, zone, half);
    }
    // A lost Falcon or New Glenn falls over on the deck and blows up; Super Heavy does that as it comes down
    const falls = 2;
    for (let a = STEP; ending === "lost" && !big && a < falls; a += STEP) {
        const angle = 54 * (a / falls) ** 2;
        first.push({ x: zone + half * Math.sin(angle * RAD), h: floor + half * (Math.cos(angle * RAD) - 1), turn: angle });
    }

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
            return { x: p.x + side * besides * Math.cos(p.turn * RAD), h: p.h - side * besides * Math.sin(p.turn * RAD), turn: p.turn };
        }
        const a = t - PARTING;
        const off = side * (besides + (solid ? (side < 0 ? 330 : 190) * ramp(0, 2.8, a) : 104 * ramp(-0.6, 2.8, a)));
        const k = ramp(11, 20, a);
        return {
            x: p.x + off * Math.cos(tilt) * (1 - k) + side * spread * k,
            h: p.h - off * Math.sin(tilt) * (1 - k),
            // Those that do not come back only fall and tumble
            turn: p.turn + side * (solid ? 9 * a + 4 * a * a : 7 * ramp(0, 1.2, a) * (1 - ramp(1.6, 4, a)))
        };
    };
    // On the way up the camera goes with what flies on, and the upper stage flies away from it at the end
    const leaving = a => {
        const p = at(second, a);
        const k = ramp(7.5, 14, a);
        return { x: p.x - 0.42 * width * k, h: p.h - 0.12 * height * k, turn: p.turn };
    };
    const flown = t => up && t >= partedAt ? leaving(t - partedAt) : up && sided && t >= PARTING ? at(core, t - PARTING)
        : at(first, t - late(t, 1) * (heavy ? 0.5 : 0));
    const boom = ending === "rud" ? 4 : ending === "break" ? 14.5 : ending === "fail" ? partedAt + (sls ? COASTS + 1.4 : 4)
        : ending === "lost" ? brake + LANDING + (big ? -0.05 : falls - 0.05) : NEVER;
    // What is left of the speed carries the cloud on for a while; the way from where it blew up
    const wreck = t => {
        if (t < boom || !up || ending === "rud") {
            return { x: 0, h: 0 };
        }
        const p = flown(boom), q = flown(boom - 0.1);
        const far = 1.1 * (1 - Math.exp((boom - t) / 1.1)) / 0.1;
        return { x: (p.x - q.x) * far, h: (p.h - q.h) * far };
    };
    const watched = t => {
        if (t < boom || !up) {
            return flown(t);
        }
        const p = flown(boom), w = wreck(t);
        return { x: p.x + w.x, h: p.h + w.h, turn: p.turn };
    };
    return {
        pad: pad,
        zone: zone,
        deck: deck,
        entry: entry || NEVER,
        // A landing begins shortly before the burn in the thin air, or high enough above the last one
        begin: up ? 0 : small ? brake - 8 : entry ? entry - 4 : brake - 12,
        // When it blows up, and how far the cloud has got since then
        boom: boom,
        wreck: wreck,
        brake: brake,
        // Electron: when it falls into the sea
        touch: !small ? brake + LANDING : ending === "down" ? brake + SINKS : ending === "drop" ? brake + DROPPED + 3.1 : NEVER,
        // and the height at which the parachute opens, in units of Parts.qml
        from: h / grain,
        turned: toShip ? NEVER : PARTING + turned,
        turnedEnd: toShip ? NEVER : PARTING + turnedEnd,
        partedAt: partedAt,
        // The stages that land: which side they are on, where they land and how much later
        landing: (sided ? [-1, 1] : [0]).map(side => ({ side: side, zone: zone + side * spread, late: late(Infinity, side) })),
        late: late,
        first: beside,
        // How hard a stage is being turned, in degrees per second squared; clockwise is above 0
        twist: (t, side) => t < PARTING || solid || look || (small && up) ? 0
            : (beside(t + 0.2, side).turn - 2 * beside(t, side).turn + beside(Math.max(PARTING, t - 0.2), side).turn) / 0.04,
        core: t => t < PARTING ? at(first, t) : at(core, t - PARTING),
        watched: watched,
        second: t => t < partedAt ? Object.assign({ age: 0 }, at(first, t)) : at(second, t - partedAt),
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
