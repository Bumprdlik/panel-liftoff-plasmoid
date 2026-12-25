// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Where a satellite is, from its two-line elements (TLE). This is the standard SGP4 model
// (Spacetrack Report #3, Vallado's 2006 revision), only the part for orbits under 225 minutes
// with a perigee above 220 km, which is what a space station needs.

const RAD = Math.PI / 180;
const EARTH = 6378.135; // km, WGS-72 like the elements themselves
const XKE = 60 / Math.sqrt(EARTH * EARTH * EARTH / 398600.8);
const J2 = 0.001082616;
const J3 = -0.00000253881;
const J4 = -0.00000165597;

// "12131-3" means 0.12131e-3
function exponent(text) {
    const m = /^\s*([+-]?)(\d+)([+-]\d)\s*$/.exec(text);
    return m ? parseFloat(m[1] + "0." + m[2] + "e" + m[3]) : 0;
}

function checksum(line) {
    let sum = 0;
    for (const c of line.slice(0, 68)) {
        sum += c === "-" ? 1 : parseInt(c) || 0;
    }
    return line.length >= 69 && sum % 10 === parseInt(line[68]);
}

// Returns the prepared orbit, or null when the text is not a usable TLE
function parse(text) {
    const lines = String(text).split(/\r?\n/).map(l => l.replace(/\s+$/, ""));
    const l1 = lines.find(l => l.startsWith("1 "));
    const l2 = lines.find(l => l.startsWith("2 "));
    if (!l1 || !l2 || !checksum(l1) || !checksum(l2)) {
        return null;
    }
    const year = parseInt(l1.slice(18, 20));
    const s = {
        epoch: Date.UTC(year < 57 ? 2000 + year : 1900 + year, 0, 1) + (parseFloat(l1.slice(20, 32)) - 1) * 86400000,
        bstar: exponent(l1.slice(53, 61)),
        inclo: parseFloat(l2.slice(8, 16)) * RAD,
        nodeo: parseFloat(l2.slice(17, 25)) * RAD,
        ecco: parseFloat("0." + l2.slice(26, 33).trim()),
        argpo: parseFloat(l2.slice(34, 42)) * RAD,
        mo: parseFloat(l2.slice(43, 51)) * RAD
    };
    const kozai = parseFloat(l2.slice(52, 63)) * 2 * Math.PI / 1440;

    const e = s.ecco;
    const omeosq = 1 - e * e;
    const rteosq = Math.sqrt(omeosq);
    const cosio = Math.cos(s.inclo);
    const sinio = Math.sin(s.inclo);
    const c2 = cosio * cosio;
    const c4 = c2 * c2;

    const ak = Math.pow(XKE / kozai, 2 / 3);
    const d1 = 0.75 * J2 * (3 * c2 - 1) / (rteosq * omeosq);
    let del = d1 / (ak * ak);
    const adel = ak * (1 - del * del - del * (1 / 3 + 134 * del * del / 81));
    del = d1 / (adel * adel);
    const no = kozai / (1 + del);
    const ao = Math.pow(XKE / no, 2 / 3);
    const con42 = 1 - 5 * c2;
    const con41 = 3 * c2 - 1;
    const po = ao * omeosq;
    if (!(no > 2 * Math.PI / 225) || !((ao * (1 - e) - 1) * EARTH > 220)) {
        return null;
    }

    const sfour = 1 + 78 / EARTH;
    const qzms24 = Math.pow((120 - 78) / EARTH, 4);
    const pinvsq = 1 / (po * po);
    const tsi = 1 / (ao - sfour);
    const eta = ao * e * tsi;
    const etasq = eta * eta;
    const eeta = e * eta;
    const psisq = Math.abs(1 - etasq);
    const coef = qzms24 * Math.pow(tsi, 4);
    const coef1 = coef / Math.pow(psisq, 3.5);
    const x1mth2 = 1 - c2;
    const cc2 = coef1 * no * (ao * (1 + 1.5 * etasq + eeta * (4 + etasq))
        + 0.375 * J2 * tsi / psisq * con41 * (8 + 3 * etasq * (8 + etasq)));
    const cc1 = s.bstar * cc2;
    const cc3 = e > 1e-4 ? -2 * coef * tsi * (J3 / J2) * no * sinio / e : 0;
    const cc4 = 2 * no * coef1 * ao * omeosq * (eta * (2 + 0.5 * etasq) + e * (0.5 + 2 * etasq)
        - J2 * tsi / (ao * psisq) * (-3 * con41 * (1 - 2 * eeta + etasq * (1.5 - 0.5 * eeta))
            + 0.75 * x1mth2 * (2 * etasq - eeta * (1 + etasq)) * Math.cos(2 * s.argpo)));
    const cc5 = 2 * coef1 * ao * omeosq * (1 + 2.75 * (etasq + eeta) + eeta * etasq);

    const t1 = 1.5 * J2 * pinvsq * no;
    const t2 = 0.5 * t1 * J2 * pinvsq;
    const t3 = -0.46875 * J4 * pinvsq * pinvsq * no;
    const xhdot1 = -t1 * cosio;
    const cc1sq = cc1 * cc1;
    const d2 = 4 * ao * tsi * cc1sq;
    const temp = d2 * tsi * cc1 / 3;
    const d3 = (17 * ao + sfour) * temp;
    const d4 = 0.5 * temp * ao * tsi * (221 * ao + 31 * sfour) * cc1;

    return Object.assign(s, {
        no, ao, con41, x1mth2, x7thm1: 7 * c2 - 1, cosio, sinio, eta, cc1, cc4, cc5, d2, d3, d4,
        mdot: no + 0.5 * t1 * rteosq * con41 + 0.0625 * t2 * rteosq * (13 - 78 * c2 + 137 * c4),
        argpdot: -0.5 * t1 * con42 + 0.0625 * t2 * (7 - 114 * c2 + 395 * c4) + t3 * (3 - 36 * c2 + 49 * c4),
        nodedot: xhdot1 + (0.5 * t2 * (4 - 19 * c2) + 2 * t3 * (3 - 7 * c2)) * cosio,
        omgcof: s.bstar * cc3 * Math.cos(s.argpo),
        xmcof: e > 1e-4 ? -2 / 3 * coef * s.bstar / eeta : 0,
        nodecf: 3.5 * omeosq * xhdot1 * cc1,
        t2cof: 1.5 * cc1,
        t3cof: d2 + 2 * cc1sq,
        t4cof: 0.25 * (3 * d3 + cc1 * (12 * d2 + 10 * cc1sq)),
        t5cof: 0.2 * (3 * d4 + 12 * cc1 * d3 + 6 * d2 * d2 + 15 * cc1sq * (2 * d2 + cc1sq)),
        xlcof: -0.25 * (J3 / J2) * sinio * (3 + 5 * cosio) / (1 + cosio),
        aycof: -0.5 * (J3 / J2) * sinio,
        delmo: Math.pow(1 + eta * Math.cos(s.mo), 3),
        sinmao: Math.sin(s.mo)
    });
}

// Position in km, in the inertial frame of the elements (x to the equinox, z to the north pole)
function position(s, ms) {
    const t = (ms - s.epoch) / 60000;
    const t2 = t * t;
    const xmdf = s.mo + s.mdot * t;
    const shift = s.omgcof * t + s.xmcof * (Math.pow(1 + s.eta * Math.cos(xmdf), 3) - s.delmo);
    let mm = xmdf + shift;
    const argpm = s.argpo + s.argpdot * t - shift;
    const nodem = s.nodeo + s.nodedot * t + s.nodecf * t2;
    const tempa = 1 - s.cc1 * t - s.d2 * t2 - s.d3 * t2 * t - s.d4 * t2 * t2;
    const tempe = s.bstar * (s.cc4 * t + s.cc5 * (Math.sin(mm) - s.sinmao));
    const templ = s.t2cof * t2 + s.t3cof * t2 * t + t2 * t2 * (s.t4cof + t * s.t5cof);
    const am = s.ao * tempa * tempa;
    const em = Math.max(1e-6, s.ecco - tempe);
    mm += s.no * templ;

    const axnl = em * Math.cos(argpm);
    const long = 1 / (am * (1 - em * em));
    const aynl = em * Math.sin(argpm) + long * s.aycof;
    const u = (mm + argpm + long * s.xlcof * axnl) % (2 * Math.PI);

    let eo = u;
    for (let i = 0; i < 10; ++i) {
        const step = (u - aynl * Math.cos(eo) + axnl * Math.sin(eo) - eo) / (1 - axnl * Math.cos(eo) - aynl * Math.sin(eo));
        eo += Math.max(-0.95, Math.min(0.95, step));
        if (Math.abs(step) < 1e-12) {
            break;
        }
    }
    const sineo = Math.sin(eo);
    const coseo = Math.cos(eo);
    const esine = axnl * sineo - aynl * coseo;
    const el2 = axnl * axnl + aynl * aynl;
    const pl = am * (1 - el2);
    const rl = am * (1 - axnl * coseo - aynl * sineo);
    const betal = Math.sqrt(1 - el2);
    const k = esine / (1 + betal);
    const sinu = am / rl * (sineo - aynl - axnl * k);
    const cosu = am / rl * (coseo - axnl + aynl * k);
    const sin2u = 2 * cosu * sinu;
    const cos2u = 1 - 2 * sinu * sinu;
    const p1 = 0.5 * J2 / pl;
    const p2 = p1 / pl;

    const r = EARTH * (rl * (1 - 1.5 * p2 * betal * s.con41) + 0.5 * p1 * s.x1mth2 * cos2u);
    const su = Math.atan2(sinu, cosu) - 0.25 * p2 * s.x7thm1 * sin2u;
    const node = nodem + 1.5 * p2 * s.cosio * sin2u;
    const inc = s.inclo + 1.5 * p2 * s.cosio * s.sinio * cos2u;
    return {
        x: r * (Math.cos(node) * Math.cos(su) - Math.sin(node) * Math.cos(inc) * Math.sin(su)),
        y: r * (Math.sin(node) * Math.cos(su) + Math.cos(node) * Math.cos(inc) * Math.sin(su)),
        z: r * Math.sin(inc) * Math.sin(su)
    };
}

// Turn of the Earth, in radians
function siderealTime(ms) {
    const d = ms / 86400000 + 2440587.5 - 2451545;
    const c = d / 36525;
    return ((280.46061837 + 360.98564736629 * d + 0.000387933 * c * c) % 360) * RAD;
}

// The observer's place in the inertial frame, and the direction straight up
function observer(place, ms) {
    const lat = place.latitude * RAD;
    const theta = siderealTime(ms) + place.longitude * RAD;
    const f = 1 / 298.257223563;
    const n = 6378.137 / Math.sqrt(1 - f * (2 - f) * Math.sin(lat) * Math.sin(lat));
    return {
        lat, theta,
        x: n * Math.cos(lat) * Math.cos(theta),
        y: n * Math.cos(lat) * Math.sin(theta),
        z: n * (1 - f) * (1 - f) * Math.sin(lat)
    };
}

// Direction from the observer: elevation above the horizon and azimuth from the north, in degrees
function look(o, dx, dy, dz) {
    const east = -Math.sin(o.theta) * dx + Math.cos(o.theta) * dy;
    const out = Math.cos(o.theta) * dx + Math.sin(o.theta) * dy;
    const north = -Math.sin(o.lat) * out + Math.cos(o.lat) * dz;
    const up = Math.cos(o.lat) * out + Math.sin(o.lat) * dz;
    return {
        elevation: Math.atan2(up, Math.sqrt(east * east + north * north)) / RAD,
        azimuth: (Math.atan2(east, north) / RAD + 360) % 360
    };
}

// Unit vector to the Sun, good to about 0.01 degree
function sun(ms) {
    const d = ms / 86400000 + 2440587.5 - 2451545;
    const g = (357.529 + 0.98560028 * d) * RAD;
    const l = (280.459 + 0.98564736 * d + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * RAD;
    const tilt = (23.439 - 0.00000036 * d) * RAD;
    return { x: Math.cos(l), y: Math.cos(tilt) * Math.sin(l), z: Math.sin(tilt) * Math.sin(l) };
}

// What the observer sees at the given moment. "visible" means that the satellite is above the
// horizon and lit by the Sun while the observer already has dusk.
function view(orbit, place, ms) {
    const p = position(orbit, ms);
    const o = observer(place, ms);
    const result = look(o, p.x - o.x, p.y - o.y, p.z - o.z);
    const s = sun(ms);
    const along = p.x * s.x + p.y * s.y + p.z * s.z;
    const aside = Math.sqrt(Math.max(0, p.x * p.x + p.y * p.y + p.z * p.z - along * along));
    result.sunlit = along > 0 || aside > 6378;
    result.dark = look(o, s.x, s.y, s.z).elevation < -6;
    result.visible = result.elevation > 0 && result.sunlit && result.dark;
    return result;
}

// Passes above the given elevation: start, end, highest point and whether any of it can be seen
function passes(orbit, place, from, hours, minElevation) {
    const height = ms => view(orbit, place, ms).elevation - minElevation;
    // The moment between a and b when the satellite rises over the limit or sinks under it
    const crossing = (a, b) => {
        const rising = height(b) > 0;
        while (b - a > 500) {
            const middle = (a + b) / 2;
            if (height(middle) > 0 === rising) {
                b = middle;
            } else {
                a = middle;
            }
        }
        return Math.round(b);
    };
    const found = [];
    // Start early enough to catch a pass that is already under way
    let ms = from - 900000;
    while (ms < from + hours * 3600000) {
        const now = height(ms);
        if (now <= 0) {
            // From far below the horizon it takes a quarter of an hour to come up
            ms += now < -30 - minElevation ? 300000 : 40000;
            continue;
        }
        const pass = { start: crossing(ms - 40000, ms), maxElevation: 0, azimuth: 0, visible: false };
        let t = pass.start;
        for (let v = view(orbit, place, t); t === pass.start || v.elevation > minElevation; v = view(orbit, place, t)) {
            pass.visible = pass.visible || v.visible;
            if (v.elevation > pass.maxElevation) {
                pass.maxElevation = v.elevation;
                pass.azimuth = v.azimuth;
            }
            t += 10000;
        }
        pass.end = crossing(t - 10000, t);
        if (pass.end > from) {
            found.push(pass);
        }
        ms = t + 40000;
    }
    return found;
}
