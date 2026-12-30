// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library
.import "launches.js" as Launches

// Streams with Czech commentary by kosmonautix.cz. Launch Library does not know them, so they come from
// the public feed of their YouTube channel, which has the last 15 videos. The streams are announced
// weeks ahead, always as "ŽIVĚ: Falcon 9 (USSF-494)".

const FEED = "https://www.youtube.com/feeds/videos.xml?channel_id=UC0CHGruew4c4sQtxVi5qntQ";
const HOUR = 3600000;

function plain(xml) {
    return xml.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#0*39;|&apos;/g, "'").replace(/&amp;/g, "&");
}

// { oldest: time of the last video in the feed, videos: streams of our rockets }, or null when it is no feed
function parse(xml) {
    const videos = [];
    let oldest = Infinity;
    for (const entry of xml.split("<entry>").slice(1)) {
        const id = /<yt:videoId>([\w-]{11})</.exec(entry);
        const title = /<title>([^<]*)</.exec(entry);
        const time = Date.parse(/<published>([^<]*)</.exec(entry)?.[1] ?? "");
        if (!id || !title || !(time > 0)) {
            continue;
        }
        oldest = Math.min(oldest, time);
        const live = /^\s*ŽIVĚ[^:]*:\s*([^(]+?)\s*\((.+)\)\s*$/i.exec(plain(title[1]));
        const rocket = live ? live[1].replace(/^super ?heavy /i, "") : "";
        const kind = live ? Launches.ROCKETS.find(r => r.pattern.test(rocket + " |"))?.kind : "";
        if (kind) {
            videos.push({ id: id[1], kind: kind, mission: live[2], time: time });
        }
    }
    return oldest < Infinity ? { oldest: oldest, videos: videos } : null;
}

// Keeps the streams that are no longer among the last 15, but not those deleted from the channel
function merge(old, feed) {
    const gone = old.filter(o => o.time < feed.oldest && !feed.videos.some(v => v.id === o.id));
    return feed.videos.concat(gone).sort((a, b) => b.time - a.time).slice(0, 40);
}

// "USSF-494" is ["ussf", "494"], "Mk1" is ["mk", "1"], "SICRAL 3A" is ["sicral", "3a"]
function words(text) {
    const simple = text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/['’]/g, "").replace(/\bmark(?= ?\d)/g, "mk");
    return (simple.match(/\d+(?:[a-z](?![a-z]))?|[a-z]+/g) ?? []).filter(w => w !== "group").map(w => w.replace(/^0+(?=\d)/, ""));
}

const hasNumber = list => list.some(w => /^\d/.test(w));

// "Blue Moon" and "BlueMoon" are the same, 1-21 and 12-1 are not
function joined(list) {
    return list.reduce((all, w) => all + (/\d[a-z]?$/.test(all) && /^\d/.test(w) ? "-" : "") + w, "");
}

// Is this one mission of the stream in the name of the flight? When in doubt it is not; a wrong stream is
// worse than the usual one
function matches(mission, name, nickname) {
    const wanted = words(mission);
    const text = joined(wanted);
    // "IM-3" is enough, but not "3 satellites" or "a"
    if (!/^[a-z]/.test(text) || text.length < (hasNumber(wanted) ? 3 : 4)) {
        return false;
    }
    // "OneWeb" alone does not say which one of them, but the names of Electron flights are whole sentences
    if (!nickname && !hasNumber(wanted) && hasNumber(words(name))) {
        return false;
    }
    return name.split(/[()&,|]/).some(part => {
        const known = words(part);
        for (let from = 0; from < known.length; from++) {
            for (let to = from + 1; to <= known.length; to++) {
                // "Haven-1" is not "Haven-1 Crew-1"
                if (joined(known.slice(from, to)) === text && !hasNumber(known.slice(0, from).concat(known.slice(to)))) {
                    return true;
                }
            }
        }
        return false;
    });
}

// The stream of a flight like those in launches.js, or null
function find(flight, videos) {
    const name = flight.name.replace(Launches.ROCKETS.find(r => r.kind === flight.kind)?.name ?? "", "");
    const nickname = flight.kind === "electron";
    // The newest one: after a scrub there is a new stream for the next attempt
    const video = videos.find(v => v.kind === flight.kind
        && [v.mission].concat(nickname ? [] : v.mission.split(/\s*[+&,\/]\s*|\s+a\s+/)).some(m => matches(m, name, nickname)));
    return video ? { url: "https://www.youtube.com/watch?v=" + video.id, by: "Kosmonautix", site: "YouTube" } : null;
}

// When to ask for the feed again: four times a day, and once more shortly before each launch, because
// a new stream may have been made after a scrub
function nextQuestion(flights, time) {
    return Math.min(time + 6 * HOUR, ...flights.filter(f => !f.flown && Launches.exact(f) && time < f.net - 1.25 * HOUR).map(f => f.net - 1.25 * HOUR));
}
