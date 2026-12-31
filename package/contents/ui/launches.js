// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Flights from Launch Library 2 (thespacedevs.com). One short list has the next launches of all
// rockets; the details with the landings are asked only for the flight that something is expected from.

const HOUR = 3600000;
const MINUTE = 60000;
const SERVICE = "https://ll.thespacedevs.com/2.3.0/launches/";

// Flights of the last days are needed for the results of the landings
function listUrl(now) {
    return SERVICE + "?mode=list&limit=100&ordering=net&net__gte=" + new Date(now - 96 * HOUR).toISOString().slice(0, 19) + "Z";
}

function flightUrl(id) {
    return SERVICE + id + "/?mode=detailed";
}

const ROCKETS = [
    { kind: "starship", name: "Starship", pattern: /^Starship( (V|Block )\d+)? \|/ },
    { kind: "falcon", name: "Falcon 9", pattern: /^Falcon 9\b/ },
    { kind: "heavy", name: "Falcon Heavy", pattern: /^Falcon Heavy\b/ },
    { kind: "glenn", name: "New Glenn", pattern: /^New Glenn\b/ },
    { kind: "sls", name: "SLS", pattern: /^(SLS|Space Launch System)\b/ },
    { kind: "electron", name: "Electron", pattern: /^Electron\b/ },
    // Those of rockets.js. "group" is their common switch in the settings; the flights have the full name of the
    // rocket, like "Long March 2D". They never land, or nobody says how it went.
    { kind: "marchOld", group: "march", name: "Long March", pattern: /^Long March (2[CD]|4[BC])\b/ },
    { kind: "marchCrew", group: "march", name: "Long March", pattern: /^Long March 2F\b/ },
    { kind: "marchTall", group: "march", name: "Long March", pattern: /^Long March 3[BC]\b/ },
    { kind: "marchBig", group: "march", name: "Long March", pattern: /^Long March 5B?\b/ },
    { kind: "marchSix", group: "march", name: "Long March", pattern: /^Long March 6A\b/ },
    { kind: "marchSeven", group: "march", name: "Long March", pattern: /^Long March 7A?\b/ },
    { kind: "marchEight", group: "march", name: "Long March", pattern: /^Long March 8A?\b/ },
    { kind: "marchNew", group: "march", name: "Long March", pattern: /^Long March (6C?|10[AB]|12[AB]?)\b/ },
    { kind: "ariane", group: "ariane", name: "Ariane 6", pattern: /^Ariane 6\d?\b/ },
    { kind: "h3Plain", group: "h3", name: "H3", pattern: /^H3-30/ },
    { kind: "h3Solid", group: "h3", name: "H3", pattern: /^H3\b/ },
    { kind: "lvm", group: "lvm", name: "LVM3", pattern: /^LVM-?3\b/ }
];

// The switch in the settings that a rocket belongs to
function groupOf(kind) {
    return ROCKETS.find(r => r.kind === kind)?.group ?? kind;
}

// Which rocket an animation is about
function kindOf(clip) {
    return /^(booster|ship)/.test(clip) ? "starship" : ROCKETS.find(r => clip.startsWith(r.kind))?.kind ?? "";
}

const NO_LANDING = { tower: false, success: null, sea: false, heli: "", none: true };

function landing(stage) {
    const l = stage ? stage.landing : null;
    return {
        // Back to the launch site; for Starship it means the catch by the tower
        tower: l?.type?.abbrev === "RTLS",
        success: typeof l?.success === "boolean" ? l.success : null,
        // On the drone ship
        sea: l?.type?.abbrev === "ASDS",
        // Picked up by a helicopter, or let go again like in May 2022
        heli: l?.type?.abbrev !== "HC" ? "" : l.success ? "Heli" : /\bcaught\b/i.test((l.description ?? "").replace(/not caught/i, "")) ? "Drop" : "",
        // No attempt to land, so there is no result to wait for
        none: !l || l.attempt === false
    };
}

// The two side boosters of Falcon Heavy as one
function together(stages) {
    const tried = stages.map(landing).filter(l => !l.none);
    return {
        tower: tried.length > 0 && tried.every(l => l.tower),
        success: tried.some(l => l.success === null) || tried.length === 0 ? null : tried.every(l => l.success),
        sea: tried.some(l => l.sea),
        heli: "",
        none: tried.length === 0
    };
}

// Lost on the pad before the flight, like Amos 6 in 2016
function lostOnPad(r) {
    return r.status.id === 4 && (/before launch/i.test(r.name)
        || /static fire|propellant load|before (launch|lift-?off|flight)|(exploded|explosion|anomaly) (while )?on the (launch ?)?pad/i.test(r.failreason || ""));
}

// Where the launch can be watched: { open: the best stream that needs no account, official: the one of
// the company itself }, or undefined when the answer says nothing about streams. SpaceX streams only on
// X, which may want an account, but somebody always shows it on YouTube too.
function streams(r) {
    if (!Array.isArray(r.vid_urls)) {
        return undefined;
    }
    const usable = r.vid_urls.filter(v => /^https:\/\/[^\s"'<>\\]+$/.test(v.url ?? "") && !/recap/i.test(v.type?.name ?? ""));
    const onX = v => /^https:\/\/([a-z]+\.)?(x|twitter)\.com\//i.test(v.url);
    const official = v => /^official/i.test(v.type?.name ?? "");
    const points = v => (official(v) ? 1000 : 0) + (v.language?.code === "en" ? 200 : 0)
        // The picture of the official stream, without anybody talking over it
        + (/re-?stream/i.test(v.type?.name ?? "") ? 100 : 0) + (v.priority ?? 0);
    const best = list => {
        const v = list.sort((a, b) => points(b) - points(a))[0];
        const site = !v ? "" : onX(v) ? "X" : /^https:\/\/([a-z]+\.)?(youtube\.com|youtu\.be)\//i.test(v.url) ? "YouTube" : v.url.split("/")[2];
        return v ? { url: v.url, by: String(v.publisher || site).replace(/[<>&]/g, ""), site: site } : null;
    };
    const open = best(usable.filter(v => !onX(v))) ?? best(usable);
    return open ? { open: open, official: best(usable.filter(official)) ?? open } : null;
}

// Keeps only our rockets and what the widget needs from the list or from the details of one flight
function simplify(text, now) {
    const answer = JSON.parse(text);
    const flights = [];
    for (const r of answer.results ?? [answer]) {
        const rocket = ROCKETS.find(k => k.pattern.test(r.name));
        if (!rocket) {
            continue;
        }
        const number = rocket.kind === "starship" ? /Flight \d+/.exec(r.name) : null;
        const stages = r.rocket?.launcher_stage;
        const core = stages?.find(s => s.type === "Core") ?? stages?.[0];
        // 3 success, 4 failure, 6 in flight, 7 partial failure, 9 payload deployed
        const flown = [3, 4, 6, 7, 9].includes(r.status.id);
        flights.push({
            id: r.id,
            kind: rocket.kind,
            lostOnPad: lostOnPad(r),
            name: (rocket.group ? r.name.split(/ *\|/)[0] : rocket.name) + (number ? " " + number[0] : ": " + r.name.replace(/^.*?\| */, "")),
            net: Date.parse(r.net),
            precision: r.net_precision ? r.net_precision.name : "",
            flown: flown,
            failed: r.status.id === 4,
            // 1 go, 5 hold
            ready: r.status.id === 1 || r.status.id === 5,
            // The landings are known only from the details that came after the launch
            detailed: flown && Array.isArray(stages),
            booster: rocket.group ? NO_LANDING : landing(core),
            sides: rocket.kind === "heavy" ? together((stages ?? []).filter(s => s !== core)) : NO_LANDING,
            ship: rocket.kind === "starship" ? landing(r.rocket?.spacecraft_stage?.[0]) : NO_LANDING,
            streams: streams(r),
            asked: now
        });
    }
    return flights;
}

function starlink(flight) {
    return flight.kind === "falcon" && /starlink/i.test(flight.name);
}

// A new list: keeps the details that are already known, and only the flights of this and the next
// month and the next one of each rocket or group of them. Those marked "later" are only for the list, nothing is asked because
// of them.
function mergeList(old, fresh, now) {
    const kinds = {};
    // A flight known only to the month has the last day of that month as its date
    const today = new Date(now);
    const end = Date.UTC(today.getUTCFullYear(), today.getUTCMonth() + 2, 1);
    const isFirst = (f, name) => !f.flown && !(name in kinds) && (kinds[name] = true);
    return fresh.filter(f => {
        const first = isFirst(f, groupOf(f.kind));
        // Starlink may be left out, so the first of the other Falcons is needed too
        const other = !starlink(f) && isFirst(f, groupOf(f.kind) + " other");
        f.later = !first && f.net >= now + 14 * 24 * HOUR;
        return first || other || f.net < Math.max(end, now + 14 * 24 * HOUR);
    }).map(f => {
        const known = old.find(o => o.id === f.id && o.detailed);
        if (known && f.flown) {
            return Object.assign({}, known, { asked: now, failed: f.failed });
        }
        // The list says nothing about the streams
        f.streams = f.streams ?? old.find(o => o.id === f.id)?.streams;
        return f;
    });
}

function mergeOne(old, fresh) {
    return old.map(o => {
        const f = fresh.find(f => f.id === o.id);
        return f ? Object.assign(f, { later: o.later }) : o;
    });
}

function exact(flight) {
    return ["Second", "Minute", "Hour"].includes(flight.precision);
}

function waiting(part) {
    return part.success === null && !part.none;
}

// How long the results of the landings are worth waiting for
function patience(flight) {
    return (flight.kind === "starship" ? 96 : 30) * HOUR;
}

// How a failed flight ended: "Break" = the whole rocket on the way up, like CRS-7, "Fail" = the upper
// stage after the separation, like Starship 7. Empty when it is no failure, or when both parts were
// lost only on the way down, like Starship 9; the landings show that.
function lostInFlight(flight) {
    if (!flight.failed || flight.lostOnPad) {
        return "";
    }
    if (flight.kind !== "starship") {
        return flight.booster.success === true || flight.booster.none ? "Fail" : "Break";
    }
    return flight.booster.success === true ? "Fail" : flight.booster.success === false && flight.ship.success === false ? "" : "Break";
}

const ALL = "LFTBS";

// What is already known about a flight, one letter for each thing: launch, failure, the two side
// boosters, booster, ship
function state(flight) {
    return !flight.detailed ? "" : "L" + (lostInFlight(flight) ? "F" : "") + (flight.sides.success !== null ? "T" : "")
        + (flight.booster.success !== null ? "B" : "") + (flight.ship.success !== null ? "S" : "");
}

function landingClip(flight) {
    const part = flight.booster;
    if (flight.kind === "starship") {
        return "booster" + (part.tower && part.success ? "Catch" : part.success ? "Splash" : "Loss");
    }
    if (flight.kind === "electron") {
        return "electron" + (part.heli || "Splash");
    }
    // The core of Falcon Heavy lands like Falcon 9
    const rocket = flight.kind === "heavy" ? "falcon" : flight.kind;
    return rocket + (!part.success ? "Loss" : part.sea ? "Drone" : part.tower && rocket === "falcon" ? "Land" : "Splash");
}

// What of a flight happened while the computer was off or asleep, as in state(). That is not played later.
// A launch is confirmed, and so played, up to about 4 minutes after it even when the computer was on. A first
// stage is down about 9 minutes after the launch, Starship itself after 66, and the results come a little
// later. So who wakes the computer up in the meantime sees what is left of the flight.
function missed(flight, since) {
    if (!flight.flown || flight.net + 4 * MINUTE >= since) {
        return "";
    }
    return "LF" + (flight.net + 20 * MINUTE < since ? "TB" : "") + (flight.net + 80 * MINUTE < since ? "S" : "");
}

function both(some, others) {
    return Array.from(ALL).filter(letter => some.includes(letter) || others.includes(letter)).join("");
}

// Animations to play: everything that has become known since the last time. The computer has been
// running without a break since the time "since".
function news(flights, seen, since) {
    const events = [];
    for (const flight of flights) {
        const before = both(missed(flight, since), seen[flight.id] ?? "");
        const known = state(flight);
        const isNew = letter => known.includes(letter) && !before.includes(letter);
        const add = clip => events.push({ clip: clip, name: flight.name });
        const lost = lostInFlight(flight);
        if (isNew("L")) {
            add(flight.kind + (flight.lostOnPad ? "Rud" : lost || "Launch"));
        } else if (isNew("F") && !(lost === "Fail" && before.includes("S"))) {
            // The launch has been played already, so only the end of it
            add(flight.kind + lost + "@" + (lost === "Fail" ? 13 : 8));
        }
        if (flight.lostOnPad || lost === "Break") {
            continue;
        }
        if (isNew("T") && flight.sides.success && flight.sides.tower) {
            add("heavySides");
        }
        if (isNew("B")) {
            add(landingClip(flight));
        }
        if (isNew("S") && !lost) {
            add("ship" + (flight.ship.tower && flight.ship.success ? "Catch" : flight.ship.success ? "Splash" : "Loss"));
        }
    }
    return events;
}

function remember(flights, seen, now, since) {
    const result = {};
    for (const flight of flights) {
        const age = now - flight.net;
        // An old launch without details will not be asked about, so there is nothing to play
        result[flight.id] = seen[flight.id] === ALL || (flight.flown && !flight.detailed && age > patience(flight)) ? ALL
            : both(missed(flight, since), flight.detailed ? state(flight) : seen[flight.id] ?? "");
    }
    return result;
}

// The next question: { at: time, id: flight, or null for the list }. The service allows 15 questions
// an hour without an account. The jitter (0 to 1) is different on each computer, so that they do not
// all ask in the same second after a launch.
function nextQuestion(flights, seen, listTime, now, jitter = 0) {
    let best = { at: listTime + (12 - 2 * jitter) * HOUR, id: null };
    const offer = (at, id) => {
        if (at < best.at) {
            best = { at: at, id: id };
        }
    };
    for (const f of flights) {
        if (!f.flown) {
            if (!exact(f) || f.later) {
                continue;
            }
            offer(listTime + (6 - jitter) * HOUR, null);
            const near = f.net - HOUR + (1 + 9 * jitter) * MINUTE;
            const after = f.net + (1.5 + 2 * jitter) * MINUTE;
            if (f.asked < near) {
                offer(near, f.id);
            } else if (f.asked < after) {
                offer(Math.min(f.asked + 10 * MINUTE, after), f.id);
            } else if (f.asked < f.net + 48 * HOUR) {
                // China often confirms a launch only after an hour, and others may need the questions meanwhile
                const pause = groupOf(f.kind) === "march" && f.asked > f.net + 15 * MINUTE ? 10 : 5;
                offer(f.asked + (f.asked < f.net + 3 * HOUR ? pause * MINUTE : HOUR), f.id);
            }
        } else if (!f.detailed) {
            if (seen[f.id] !== ALL && now - f.net < patience(f)) {
                offer(0, f.id);
            }
        } else if (seen[f.id] !== ALL && !f.lostOnPad && f.asked < f.net + patience(f) && [f.booster, f.sides, f.ship].some(waiting)) {
            // A Falcon is down 8 or 9 minutes after the launch, and the result is known soon after that
            const down = f.net + (11 + jitter) * MINUTE;
            if (["falcon", "heavy"].includes(f.kind) && f.asked < down) {
                offer(down, f.id);
            } else {
                offer(f.asked + (f.asked < f.net + 3 * HOUR && (waiting(f.booster) || waiting(f.sides)) ? 5 * MINUTE : HOUR), f.id);
            }
        }
    }
    return best;
}

// The rocket stands on the pad from 15 minutes before the planned time to 15 minutes after it. When the
// launch slips, it comes back before the new time. A time known only to the hour is not enough for that.
// After a break the rocket may be gone already, so past the planned time it waits for a new answer.
function onPad(flights, now, since) {
    return flights.find(f => !f.flown && f.ready && ["Second", "Minute"].includes(f.precision) && (f.net > now || f.asked >= since)
        && Math.abs(now - f.net) < 15 * MINUTE) || null;
}

// An answer about one flight may have moved it, so sort them again
function upcoming(flights) {
    return flights.filter(f => !f.flown).sort((a, b) => a.net - b.net);
}

// What the list shows: a flight that can be watched stays there for a while after the launch
function listed(flights, now) {
    return flights.filter(f => !f.flown || ((f.streams || f.channel) && now - f.net < 45 * MINUTE)).sort((a, b) => a.net - b.net);
}

function next(flights) {
    return upcoming(flights)[0] || null;
}

// How long until the launch, in the two largest units: [days, hours, minutes]; null when the day is
// not known or the time is over
function countdown(flight, now) {
    const left = Math.ceil((flight.net - now) / MINUTE);
    return !exact(flight) || left <= 0 ? null : [Math.floor(left / 1440), Math.floor(left / 60) % 24, left % 60];
}
