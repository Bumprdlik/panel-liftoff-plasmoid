// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library
.import "launches.js" as Launches

// Streams with commentary in other languages. Launch Library does not know them, so they come from the
// public feeds of the YouTube channels; a feed has the last 15 videos.

const HOUR = 3600000;
const MINUTE = 60000;

// "planned": announces the streams weeks ahead, always as "ŽIVĚ: Falcon 9 (USSF-494)". The others show
// them only shortly before the launch and name them freely.
const CHANNELS = {
    kosmonautix: { by: "Kosmonautix", id: "0CHGruew4c4sQtxVi5qntQ", planned: true },
    senkrechtstarter: { by: "Senkrechtstarter", id: "xKve2IFHOPx7NR4BQw16zw" },
    frontera: { by: "Frontera Espacial", id: "urxSOUxQszWp-5juh48wmg" },
    ufotinik: { by: "UFOTINIK", id: "mzE9RqR_6_F6ib_yirMn2Q" },
    spacetoday: { by: "SpaceToday", id: "_Fk7hHbl7vv_7K8tYqJd5A" }
};

function known(source) {
    return CHANNELS.hasOwnProperty(source);
}

// UULV is the list of the live streams of a channel, without its other videos
function feedUrl(source) {
    const channel = CHANNELS[source];
    return "https://www.youtube.com/feeds/videos.xml?" + (channel.planned ? "channel_id=UC" : "playlist_id=UULV") + channel.id;
}

function plain(xml) {
    return xml.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#0*39;|&apos;/g, "'").replace(/&amp;/g, "&");
}

// "ŽIVĚ: Falcon 9 (USSF-494)" is { kind: "falcon", mission: "USSF-494" }; null for anything else
function planned(title) {
    const live = /^\s*ŽIVĚ[^:]*:\s*([^(]+?)\s*\((.+)\)\s*$/i.exec(title);
    const rocket = live ? live[1].replace(/^super ?heavy /i, "").replace(/^(CZ|Dlouhý pochod)[ -]*/i, "Long March ") : "";
    const kind = live ? Launches.ROCKETS.find(r => r.pattern.test(rocket + " |"))?.kind : "";
    return kind ? { kind: kind, mission: live[2] } : null;
}

// { oldest: time of the last video in the feed, videos }, or null when it is no feed
function parse(xml, source) {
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
        const name = plain(title[1]);
        if (!CHANNELS[source].planned || planned(name)) {
            videos.push({ id: id[1], title: name, time: time });
        }
    }
    return oldest < Infinity ? { oldest: oldest, videos: videos } : null;
}

// Keeps the planned streams that are no longer among the last 15, but not those deleted from the channel
function merge(old, feed, source) {
    if (!CHANNELS[source].planned) {
        return feed.videos;
    }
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

function findPlanned(flight, name, videos) {
    const nickname = flight.kind === "electron";
    return videos.find(v => {
        const { kind, mission } = planned(v.title) ?? {};
        return Launches.groupOf(kind) === Launches.groupOf(flight.kind)
            && [mission].concat(nickname ? [] : mission.split(/\s*[+&,\/]\s*|\s+a\s+/)).some(m => matches(m, name, nickname));
    });
}

// Is this group of words in the list, and not only as a part of a longer number?
function contains(list, wanted) {
    const text = joined(wanted);
    for (let from = 0; from < list.length; from++) {
        for (let to = from + 1; to <= list.length; to++) {
            if (joined(list.slice(from, to)) === text) {
                return !hasNumber(list.slice(to, to + 1)) || !hasNumber(wanted);
            }
        }
    }
    return false;
}

// "CRS-2 SpX-36" is ["crs", "2"] and ["spx", "36"]
function numbered(list) {
    const groups = [];
    list.forEach((w, i) => {
        if (/^\d/.test(w) && groups.length > 0 && /^\d/.test(list[i - 1])) {
            groups[groups.length - 1].push(w);
        } else if (/^\d/.test(w)) {
            groups.push([list[i - 1] ?? "", w]);
        }
    });
    return groups;
}

// Is the flight in a freely written title, like "SpaceX lanza la misión secreta USSF-491 en un Falcon 9"?
function mentions(title, flight, name) {
    const list = words(title);
    const rockets = Launches.ROCKETS.filter(r => contains(list, words(r.name))).map(r => r.kind);
    const named = rockets.includes(flight.kind);
    if (rockets.length > 0 && !named) {
        return false;
    }
    if (flight.kind === "starship") {
        const number = words(name).find(w => /^\d/.test(w));
        return named && number !== undefined && ["flight", "flug", "vuelo", "vol", "voo", "starship"].some(w => contains(list, [w, number]));
    }
    return name.split(/[()]/).some(part => {
        const mission = words(part);
        const groups = numbered(mission);
        if (groups.length > 0) {
            return groups.every(g => /^[a-z]{2}/.test(g[0]) && contains(list, g));
        }
        return named && joined(mission).length >= 4 && (flight.kind === "electron" || !hasNumber(words(name))) && contains(list, mission);
    });
}

// An attempt that was called off, or one of the later streams about the way back
const ASIDE = /scrub|annul|report|abgesagt|tracking|catch|croisi|(?:^|[\s(-])parte?\b|[23]\/3|cattura|pousar|ship landung/i;

function findNamed(flight, name, videos) {
    // An older one is about an attempt that did not fly
    const found = videos.filter(v => v.time > flight.net - 20 * HOUR && mentions(v.title, flight, name));
    return found.find(v => !ASIDE.test(v.title)) ?? (flight.flown ? found[0] : undefined);
}

// The stream of a flight like those in launches.js, or null. The newest one: after a scrub there is a new
// stream for the next attempt
function find(flight, videos, source) {
    const name = flight.name.replace(/^[^:]*: /, "").replace(Launches.ROCKETS.find(r => r.kind === flight.kind)?.name ?? "", "");
    const video = (CHANNELS[source].planned ? findPlanned : findNamed)(flight, name, videos);
    return video ? { url: "https://www.youtube.com/watch?v=" + video.id, by: CHANNELS[source].by, site: "YouTube" } : null;
}

// When to ask for the feed again: four times a day, and before each launch. A planned stream may have been
// replaced after a scrub; the others show up in the last hour, so ask until there is one.
function nextQuestion(flights, time, source) {
    const planned = CHANNELS[source].planned;
    const before = planned ? [75] : [75, 40, 20, 5];
    const times = flights.filter(f => !f.flown && Launches.exact(f) && (planned || !f.channel))
        // QML does not know flatMap
        .reduce((all, f) => all.concat(before.map(m => f.net - m * MINUTE)), []);
    return Math.min(time + 6 * HOUR, ...times.filter(t => t > time));
}
