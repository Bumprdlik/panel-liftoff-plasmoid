// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// Reads coordinates the way maps write them: "50.0875, 14.4213", "50.0875N, 14.4213E",
// "N 50.0875, E 14.4213" or "50°5'15.0"N 14°25'16.7"E". Returns null when it is something else.
function parse(text) {
    text = String(text).trim();
    const value = "(-?\\d+(?:\\.\\d+)?)\\s*°?\\s*(?:(\\d+(?:\\.\\d+)?)\\s*['′’]\\s*)?(?:(\\d+(?:\\.\\d+)?)\\s*(?:[\"″”]|'')\\s*)?";
    const first = /^[NSEW]/i.test(text);
    const one = first ? "([NSEW])\\s*" + value : value + "([NSEW]?)";
    const m = new RegExp("^" + one + "[\\s,;]+" + one + "$", "i").exec(text);
    if (!m) {
        return null;
    }
    const read = g => {
        const [side, degrees, minutes, seconds] = first ? g : [g[3], g[0], g[1], g[2]];
        const size = Math.abs(parseFloat(degrees)) + parseFloat(minutes || 0) / 60 + parseFloat(seconds || 0) / 3600;
        const letter = side.toUpperCase();
        return { letter, number: degrees.startsWith("-") !== (letter === "S" || letter === "W") ? -size : size };
    };
    let a = read(m.slice(1, 5));
    let b = read(m.slice(5, 9));
    if ("EW".includes(a.letter || "-") && "NS".includes(b.letter || "-")) {
        [a, b] = [b, a];
    }
    if ("EW".includes(a.letter || "-") || "NS".includes(b.letter || "-") || Math.abs(a.number) > 90 || Math.abs(b.number) > 180) {
        return null;
    }
    return { latitude: a.number, longitude: b.number };
}
