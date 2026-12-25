// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Starship and Falcon 9 flights from Launch Library 2 (thespacedevs.com)

const HOUR = 3600000;

// With an id only that flight, which is a much shorter answer
function url(kind, now, id) {
    if (id) {
        return "https://ll.thespacedevs.com/2.3.0/launches/" + id + "/?mode=detailed";
    }
    // Flights of the last days are needed for the results of the landings. Falcons fly every other
    // day and their boosters land in ten minutes.
    const falcon = kind === "falcon";
    return "https://ll.thespacedevs.com/2.3.0/launches/?"
        + (falcon ? "rocket__configuration__name=Falcon%209&limit=5" : "search=starship&limit=3") + "&ordering=net&mode=detailed&net__gte="
        + new Date(now - (falcon ? 30 : 96) * HOUR).toISOString().slice(0, 19) + "Z";
}

function landing(stages) {
    const l = stages && stages[0] ? stages[0].landing : null;
    return {
        // Back to the launch site means the catch by the tower
        tower: !!l && !!l.type && l.type.abbrev === "RTLS",
        success: l && typeof l.success === "boolean" ? l.success : null,
        // On the drone ship
        sea: !!l && !!l.type && l.type.abbrev === "ASDS",
        // No attempt to land, so there is no result to wait for
        none: !l || l.attempt === false
    };
}

const NO_LANDING = { tower: false, success: null, sea: false, none: true };

// Lost on the pad before the flight, like Amos 6 in 2016
function lostOnPad(r) {
    return r.status.id === 4 && (/before launch/i.test(r.name)
        || /static fire|propellant load|before (launch|lift-?off|flight)|(exploded|explosion|anomaly) (while )?on the (launch ?)?pad/i.test(r.failreason || ""));
}

// Keeps only what the widget needs, the answers are long
function simplify(kind, text) {
    const answer = JSON.parse(text);
    const results = answer.results ?? [answer];
    const falcon = kind === "falcon";
    return results.filter(r => falcon || /^Starship \|/.test(r.name)).map(r => {
        const flight = /Flight \d+/.exec(r.name);
        return {
            id: r.id,
            kind: kind,
            lostOnPad: lostOnPad(r),
            name: falcon ? "Falcon 9: " + r.name.replace(/^.*?\| */, "") : flight ? "Starship " + flight[0] : r.name.replace("Starship | ", "Starship: "),
            net: Date.parse(r.net),
            precision: r.net_precision ? r.net_precision.name : "",
            // 3 success, 4 failure, 6 in flight, 7 partial failure, 9 payload deployed
            flown: [3, 4, 6, 7, 9].includes(r.status.id),
            failed: r.status.id === 4,
            // 1 go, 5 hold
            ready: r.status.id === 1 || r.status.id === 5,
            booster: landing(r.rocket ? r.rocket.launcher_stage : null),
            ship: falcon ? NO_LANDING : landing(r.rocket ? r.rocket.spacecraft_stage : null)
        };
    });
}

function exact(flight) {
    return ["Second", "Minute", "Hour"].includes(flight.precision);
}

// How a failed flight ended: "Break" = the whole rocket on the way up, like CRS-7, "Fail" = the upper
// stage after the separation, like Starship 7. Empty when it is no failure, or when both parts were
// lost only on the way down, like Starship 9; the landings show that.
function lostInFlight(flight) {
    if (!flight.failed || flight.lostOnPad) {
        return "";
    }
    if (isFalcon(flight)) {
        return flight.booster.success === true || flight.booster.none ? "Fail" : "Break";
    }
    return flight.booster.success === true ? "Fail" : flight.booster.success === false && flight.ship.success === false ? "" : "Break";
}

// What is already known about a flight, one letter for each thing
function state(flight) {
    return (flight.flown ? "L" : "") + (lostInFlight(flight) ? "F" : "") + (flight.flown && flight.booster.success !== null ? "B" : "")
        + (flight.flown && flight.ship.success !== null ? "S" : "");
}

function isFalcon(flight) {
    return flight.kind === "falcon";
}

function clip(part, prefix) {
    if (prefix === "falcon") {
        return !part.success ? "falconLoss" : part.sea ? "falconDrone" : part.tower ? "falconLand" : "falconSplash";
    }
    return prefix + (part.tower && part.success ? "Catch" : part.success ? "Splash" : "Loss");
}

// Animations to play: everything that has become known since the last time. A flight seen for the
// first time counts only when it is less than a day old.
function news(flights, seen, now) {
    const events = [];
    for (const flight of flights) {
        const before = flight.id in seen ? seen[flight.id] : now - flight.net < 24 * HOUR ? "" : "LFBS";
        const known = state(flight);
        const isNew = letter => known.includes(letter) && !before.includes(letter);
        const rocket = isFalcon(flight) ? "falcon" : "starship";
        const lost = lostInFlight(flight);
        if (isNew("L")) {
            events.push({ clip: rocket + (flight.lostOnPad ? "Rud" : lost || "Launch"), name: flight.name });
        } else if (isNew("F") && !(lost === "Fail" && before.includes("S"))) {
            // The launch has been played already, so only the end of it
            events.push({ clip: rocket + lost + "@" + (lost === "Fail" ? 13 : 8), name: flight.name });
        }
        if (flight.lostOnPad || lost === "Break") {
            continue;
        }
        if (isNew("B")) {
            events.push({ clip: clip(flight.booster, isFalcon(flight) ? "falcon" : "booster"), name: flight.name });
        }
        if (isNew("S") && !lost) {
            events.push({ clip: clip(flight.ship, "ship"), name: flight.name });
        }
    }
    return events;
}

function remember(flights) {
    const seen = {};
    for (const flight of flights) {
        seen[flight.id] = state(flight);
    }
    return seen;
}

function waiting(part) {
    return part.success === null && !part.none;
}

// The only flight that something is expected from now, or null when there is none or more of them
function awaited(flights, now) {
    const active = flights.filter(f => {
        const since = now - f.net;
        return f.flown ? !f.lostOnPad && (waiting(f.booster) || waiting(f.ship)) && since < (isFalcon(f) ? 30 : 96) * HOUR
            : exact(f) && since > -1.2 * HOUR && since < 3 * HOUR;
    });
    return active.length === 1 ? active[0].id : null;
}

// When to ask again. The service allows 15 questions an hour without an account. The jitter (0 to 1)
// is different on each computer, so that they do not all ask in the same second after a launch.
function nextCheck(flights, now, jitter = 0) {
    let wait = (12 - 2 * jitter) * HOUR;
    for (const flight of flights) {
        const since = now - flight.net;
        if (!flight.flown) {
            if (!exact(flight)) {
                continue;
            }
            if (since < -HOUR) {
                wait = Math.min(wait, (6 - jitter) * HOUR, -since - HOUR + (1 + 9 * jitter) * 60000);
            } else if (since < 0) {
                wait = Math.min(wait, 10 * 60000, -since + (1.5 + 2 * jitter) * 60000);
            } else {
                wait = Math.min(wait, since < 3 * HOUR ? 5 * 60000 : HOUR);
            }
        } else if (flight.lostOnPad) {
            continue;
        } else if (waiting(flight.booster) && since < 3 * HOUR) {
            wait = Math.min(wait, 5 * 60000);
        } else if ((waiting(flight.booster) || waiting(flight.ship)) && since < (isFalcon(flight) ? 30 : 96) * HOUR) {
            wait = Math.min(wait, HOUR);
        }
    }
    return now + wait;
}

// The rocket stands on the pad in the last hour before the planned time, and up to three hours after
// it. Falcons fly so often that they come only 20 minutes before.
function onPad(flights, now) {
    return flights.find(f => !f.flown && f.ready && exact(f) && now > f.net - (isFalcon(f) ? HOUR / 3 : HOUR) && now < f.net + 3 * HOUR) || null;
}

function next(flights) {
    return flights.find(f => !f.flown) || null;
}
