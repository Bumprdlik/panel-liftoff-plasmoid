/*
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import "orbit.js" as Orbit
import "place.js" as Place
import "launches.js" as Launches
import "channels.js" as Channels
import "shared.js" as Shared

PlasmoidItem {
    id: root

    readonly property bool inPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        || Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    // In the system tray, which is in the panel but draws its own frame and heading around its widgets
    readonly property bool inTray: (Plasmoid.containmentDisplayHints & PlasmaCore.Types.ContainmentDrawsPlasmoidHeading) !== 0
    // On the desktop the whole flight plays over the wallpaper, under the icons and widgets
    readonly property bool onDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
    // Nothing but the flights is seen on the desktop, the widget shows up in the edit mode
    readonly property bool listHidden: onDesktop && !Plasmoid.configuration.showList && !(Plasmoid.containment?.corona?.editMode ?? false)
    // The frame around the widget on the desktop, or null. The desktop does not hide widgets by their status
    property Item deskFrame: null
    Binding {
        target: root.deskFrame
        when: root.deskFrame !== null
        property: "visible"
        value: !root.listHidden
    }
    // The item of the whole desktop, or null
    property Item deskItem: null
    // The item of the whole panel, or null when the widget is not in a panel
    property Item panelItem: null
    // The object with the data inside Plasma's weather widget; it knows the place
    property QtObject weatherControl: null

    readonly property string weatherPlace: {
        const station = weatherControl?.forecast?.station;
        const known = typeof station?.latitude === "number" && typeof station?.longitude === "number";
        return known ? station.latitude.toFixed(2) + ", " + station.longitude.toFixed(2) : "";
    }
    // Keep the last known place, the weather may come late or not at all
    onWeatherPlaceChanged: {
        if (weatherPlace !== "") {
            Plasmoid.configuration.weatherPlace = weatherPlace;
            Shared.place.text = weatherPlace;
        }
    }
    // The desktop has no weather widget next to it, so it asks the one that is in the panel
    function sharePlace() {
        if (!Plasmoid.configuration.placeFromWeather) {
            if (place) {
                Shared.place.text = Plasmoid.configuration.place;
            }
        } else if (weatherPlace === "" && Shared.place.text !== "" && Shared.place.text !== Plasmoid.configuration.weatherPlace) {
            Plasmoid.configuration.weatherPlace = Shared.place.text;
        }
    }

    readonly property var place: Place.parse(Plasmoid.configuration.placeFromWeather
        ? Plasmoid.configuration.weatherPlace : Plasmoid.configuration.place)
    readonly property var orbit: Orbit.parse(Plasmoid.configuration.orbit)
    readonly property int minElevation: Plasmoid.configuration.minElevation

    property var passes: []
    property double plannedAt: 0
    // The pass that is going on now, or null
    property var pass: null
    property real progress: 0
    property bool bright: false

    onPlaceChanged: plan()
    onOrbitChanged: plan()
    onMinElevationChanged: plan()
    readonly property bool showIss: Plasmoid.configuration.showIss
    onShowIssChanged: plan()

    // Whether something is played over the panel now
    readonly property bool opened: show.running || starship.waiting
    // The rocket flies over the icons from the end of the panel, or the widget opens some room for it
    // and closes it afterwards
    readonly property bool makeRoom: Plasmoid.configuration.makeRoom && !inTray
    onMakeRoomChanged: arrange()
    // How much room the other widgets can give up along the panel, or -1 when it is not known
    property real spare: -1
    readonly property real length: !panelItem ? 0 : Plasmoid.formFactor === PlasmaCore.Types.Vertical ? panelItem.height : panelItem.width
    // Half of it, so that the others stay usable; with more the icons of the windows shrink to dots
    readonly property real mostRoom: spare >= 0 ? spare / 2 : (length - 300) * 0.16 * Math.max(1, starship.size)
    // Too little to see anything for 20 minutes; the launch itself is short and takes some anyway
    readonly property bool crowded: makeRoom && mostRoom < 40
    readonly property real wantedRoom: Math.min(starship.fullRoom, makeRoom ? Math.max(40, mostRoom) : length / 2)
    property real room: opened && makeRoom && panelItem !== null ? wantedRoom : 0
    Behavior on room {
        NumberAnimation { duration: 1200; easing.type: Easing.InOutQuad }
    }
    onRoomChanged: arrange()

    // The panel keeps its widgets in a grid with one row or column. Each has a smallest size there, and
    // what it has above that can be given up. With the own room the sum stays the same when it opens.
    function measure() {
        let own = root;
        while (own.parent && own.parent !== panelItem && own.parent.columnSpacing === undefined) {
            own = own.parent;
        }
        const grid = own.parent;
        if (!panelItem || !grid || grid.columnSpacing === undefined) {
            spare = -1;
            return;
        }
        const vertical = Plasmoid.formFactor === PlasmaCore.Types.Vertical;
        let sum = own.visible ? 0 : -(vertical ? grid.rowSpacing : grid.columnSpacing);
        for (const item of grid.children) {
            if (item.visible) {
                sum += vertical ? item.height - (item === own ? 0 : Math.max(0, item.Layout.minimumHeight))
                    : item.width - (item === own ? 0 : Math.max(0, item.Layout.minimumWidth));
            }
        }
        // Rounding moves it by a pixel or two, and the rocket should not tremble
        if (Math.abs(sum - spare) > 4) {
            spare = Math.max(0, sum);
        }
    }

    // The ground is at the end of that room and the sky is the rest of the panel, on the longer side
    function arrange() {
        if (!panelItem) {
            return;
        }
        const w = panelItem.width;
        const h = panelItem.height;
        const at = root.mapToItem(panelItem, 0, 0);
        if (!makeRoom) {
            // From the nearer end; a hidden widget has no place in the panel, so from the right one
            starship.limit = wantedRoom;
            starship.mirrored = !root.visible || at.x + root.width / 2 > w / 2;
            starship.x = 0;
            starship.y = 0;
            starship.width = w;
            starship.height = h;
            return;
        }
        let sky = Qt.rect(0, 0, w, h);
        // Not everything that it asked for has to be there, a full panel pushes it over the edge
        const vertical = Plasmoid.formFactor === PlasmaCore.Types.Vertical;
        const got = (vertical ? h - at.y : w - at.x);
        starship.limit = room > wantedRoom * 0.98 ? Math.max(30, Math.min(wantedRoom, got)) : wantedRoom;
        if (Plasmoid.formFactor === PlasmaCore.Types.Vertical) {
            // Down to the very edge when the widget is the last one
            const bottom = h - at.y - root.height < 16 ? h : at.y + root.height;
            if (bottom > 3 * wantedRoom) {
                sky = Qt.rect(0, 0, w, bottom);
            }
        } else {
            const right = w - at.x - root.width < 16 ? w : at.x + root.width;
            const left = at.x < 16 ? 0 : at.x;
            starship.mirrored = at.x + root.width / 2 > w / 2;
            sky = starship.mirrored ? Qt.rect(0, 0, right, h) : Qt.rect(left, 0, w - left, h);
        }
        starship.x = sky.x;
        starship.y = sky.y;
        starship.width = sky.width;
        starship.height = sky.height;
    }

    // The rockets
    readonly property var shown: ({
        starship: Plasmoid.configuration.showStarship,
        falcon: Plasmoid.configuration.showFalcon,
        heavy: Plasmoid.configuration.showHeavy,
        glenn: Plasmoid.configuration.showGlenn,
        sls: Plasmoid.configuration.showSls,
        electron: Plasmoid.configuration.showElectron,
        march: Plasmoid.configuration.showMarch,
        ariane: Plasmoid.configuration.showAriane,
        h3: Plasmoid.configuration.showH3,
        lvm: Plasmoid.configuration.showLvm
    })
    readonly property bool skipStarlink: Plasmoid.configuration.skipStarlink
    readonly property var flights: JSON.parse(Plasmoid.configuration.flights).filter(f => f.asked > 0 && wanted(f))
    onFlightsChanged: Qt.callLater(tick)
    // The channel with commentary in another language, or empty; then nothing is asked of YouTube
    readonly property string channel: Channels.known(Plasmoid.configuration.streamSource) ? Plasmoid.configuration.streamSource : ""
    // What is known about its streams: { source, time, list }
    readonly property var videos: {
        const saved = JSON.parse(Plasmoid.configuration.videos);
        return saved.source === channel ? saved : { source: channel, time: 0, list: [] };
    }
    // The flights for the list, with the streams of that channel
    readonly property var watchable: channel === "" ? flights
        : flights.map(f => Object.assign({}, f, { channel: Channels.find(f, videos.list, channel) }))

    function wanted(flight) {
        return shown[Launches.groupOf(flight.kind ?? "starship")] && !(skipStarlink && Launches.starlink(flight));
    }
    readonly property bool showPad: onDesktop ? Plasmoid.configuration.showPadOnDesktop : Plasmoid.configuration.showPad
    onShowPadChanged: tick()
    // The flight that is about to start, or null
    property var pad: null
    // Animations waiting to be played
    property var queue: []
    // Since when the computer has been running without a break; what flew before that is not played
    property real since: Date.now()
    property real lastTick: since

    function noticeBreak(now) {
        // tick() comes every 5 seconds, so a longer gap means that the computer was asleep
        if (Math.abs(now - lastTick) > 2 * 60000) {
            since = now;
            queue = [];
        }
        lastTick = now;
    }

    // The versions up to 1.1.1 always showed the list on the desktop. Who has it there keeps it after the
    // update, a new widget starts without it. Must come before anything is downloaded or taken over.
    function keepList() {
        if (!Plasmoid.configuration.canHideList) {
            if (Plasmoid.configuration.flightsTime !== "0" || Plasmoid.configuration.orbitTime !== "0") {
                Plasmoid.configuration.showList = true;
            }
            Plasmoid.configuration.canHideList = true;
        }
    }

    // Takes over what another widget has downloaded, or offers what this one remembers from the last time
    function shareAnswers() {
        keepList();
        const own = Number(Plasmoid.configuration.flightsTime);
        const answer = Shared.launches.answer;
        if (answer && answer.time > own) {
            received(answer);
        } else if (!answer) {
            const flights = JSON.parse(Plasmoid.configuration.flights);
            // The older versions kept less
            const usable = flights.length > 0 && flights.every(f => f.asked > 0);
            Shared.launches.answer = { time: own, listTime: usable ? Number(Plasmoid.configuration.listTime) : 0, flights: usable ? flights : [] };
        }
    }

    function received(answer) {
        const now = Date.now();
        noticeBreak(now);
        const seen = JSON.parse(Plasmoid.configuration.seen);
        queue = queue.concat(Launches.news(answer.flights.filter(wanted), seen, since).map(e => e.clip));
        Plasmoid.configuration.seen = JSON.stringify(Launches.remember(answer.flights, seen, now, since));
        // First, so that the launch goes on from the pad
        play();
        Plasmoid.configuration.flights = JSON.stringify(answer.flights);
        Plasmoid.configuration.flightsTime = String(answer.time);
        Plasmoid.configuration.listTime = String(answer.listTime);
        tick();
    }

    // Plays the next animation, but not under a fullscreen window where nobody would see it
    function play() {
        if (onDesktop) {
            playOnDesktop();
            return;
        }
        if (queue.length === 0 || show.running || tasks.fullScreen || panelItem === null) {
            return;
        }
        measure();
        // From the pad the launch goes on without a break
        // "name@8" starts at the 8th second
        const [act, from] = queue[0].split("@");
        const fromPad = starship.waiting && !from && /(Launch|Rud|Fail|Break)$/.test(act) && starship.kind === Launches.kindOf(act);
        starship.act = act;
        starship.start = Number(from ?? 0);
        queue = queue.slice(1);
        starship.progress = (fromPad ? 1.2 : starship.start) / starship.duration;
        opening.duration = fromPad || !makeRoom ? 0 : 1300;
        show.restart();
    }

    // When the flight over the desktop started, or 0
    property double deskStart: 0
    // The same animations as in the panel and at the same moment; only a launch takes longer, as the camera
    // goes with the rocket
    function playOnDesktop() {
        if (queue.length === 0 || deskStart > 0 || deskItem === null) {
            return;
        }
        const [act, from] = queue[0].split("@");
        const fromPad = desk.waiting && !from && /(Launch|Rud|Fail|Break)$/.test(act) && root.pad.kind === Launches.kindOf(act);
        queue = queue.slice(1);
        desk.act = act;
        desk.late = from !== undefined;
        desk.progress = 0;
        desk.playing = true;
        const length = (desk.item.duration - desk.item.start) * 1000;
        deskEnd.interval = length;
        // It has faded in on the pad already
        deskStart = Date.now() - (fromPad ? 1600 : 0);
        deskEnd.start();
        tasks.update();
        showDesk();
    }

    // The flight goes on by the clock. Under windows there is nothing of it, no picture and no animation,
    // and when they are gone it is where it should be by then.
    function showDesk() {
        if (deskStart === 0) {
            return;
        }
        deskShow.stop();
        const gone = Math.max(0, Date.now() - deskStart);
        const left = deskEnd.interval - gone;
        if (tasks.covered || left <= 0) {
            desk.playing = false;
            return;
        }
        desk.progress = gone / deskEnd.interval;
        desk.playing = true;
        deskShow.from = desk.progress;
        deskShow.duration = left;
        deskShow.start();
    }

    function endDesk() {
        deskShow.stop();
        deskEnd.stop();
        desk.playing = false;
        deskStart = 0;
    }

    function startPreview(name) {
        if (name === "iss") {
            preview.restart();
        } else if (onDesktop) {
            queue = [name].concat(queue);
            endDesk();
            play();
        } else {
            queue = [name].concat(queue);
            show.stop();
            play();
        }
    }

    readonly property string previewRequest: Plasmoid.configuration.preview
    onPreviewRequestChanged: {
        const [name, time] = previewRequest.split(":");
        // Not the old one that is read at the start
        if (Math.abs(Date.now() - Number(time)) < 5000) {
            startPreview(name);
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: Object.values(root.shown).includes(true)
        triggeredOnStart: true
        onTriggered: {
            root.shareAnswers();
            const now = Date.now();
            const shared = Shared.launches;
            const last = shared.answer;
            if (now < shared.nextTry) {
                return;
            }
            const question = Launches.nextQuestion(root.flights, JSON.parse(Plasmoid.configuration.seen), last.listTime, now, Shared.jitter);
            if (now < question.at) {
                return;
            }
            // Never more than 14 questions an hour
            shared.nextTry = now + 4.5 * 60000;
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE) {
                    return;
                }
                const time = Date.now();
                if (request.status === 200) {
                    const fresh = Launches.simplify(request.responseText, time);
                    shared.answer = question.id
                        ? { time: time, listTime: last.listTime, flights: Launches.mergeOne(last.flights, fresh) }
                        : { time: time, listTime: time, flights: Launches.mergeList(last.flights, fresh, time) };
                    root.shareAnswers();
                } else {
                    // No network yet, or too many questions from this address; that says when to come back
                    const pause = Number(request.getResponseHeader("Retry-After")) || 3600;
                    shared.nextTry = time + (request.status === 0 ? 120 : Math.max(300, Math.min(7200, pause)) + 60 * Shared.jitter) * 1000;
                    if (request.status === 404) {
                        // This flight is not in the database any more, so the list is old
                        last.listTime = 0;
                        last.flights = last.flights.filter(f => f.id !== question.id);
                    }
                }
            };
            request.open("GET", question.id ? Launches.flightUrl(question.id) : Launches.listUrl(now));
            request.send();
        }
    }

    TaskManager.TasksModel {
        id: tasks
        property bool fullScreen: false
        // Nothing of the desktop can be seen; known only while something flies there
        readonly property bool watching: root.onDesktop && (root.deskStart > 0 || root.pass !== null)
        onWatchingChanged: update()
        property bool covered: false
        filterByScreen: true
        screenGeometry: (root.panelItem?.plasmoid ?? Plasmoid.containment)?.screenGeometry ?? Qt.rect(0, 0, 0, 0)
        filterByCurrentVirtualDesktop: true
        filterMinimized: true
        groupMode: TaskManager.TasksModel.GroupDisabled
        function update() {
            let full = false;
            let large = false;
            const windows = [];
            for (let row = 0; row < count && !full; ++row) {
                full = data(makeModelIndex(row), TaskManager.AbstractTasksModel.IsFullScreen) === true;
                if (watching) {
                    large = large || data(makeModelIndex(row), TaskManager.AbstractTasksModel.IsMaximized) === true;
                    windows.push(data(makeModelIndex(row), TaskManager.AbstractTasksModel.Geometry));
                }
            }
            fullScreen = full;
            covered = full || large || hidden(windows);
        }
        // A large window or several next to each other can cover the desktop too, up to the gaps between them
        function hidden(windows) {
            const free = root.deskItem?.availableScreenRect;
            if (windows.length === 0 || !free) {
                return false;
            }
            let seen = 0;
            for (let i = 0; i < 24 * 16 && seen < 12; ++i) {
                const x = screenGeometry.x + free.x + free.width * (i % 24 + 0.5) / 24;
                const y = screenGeometry.y + free.y + free.height * (Math.floor(i / 24) + 0.5) / 16;
                seen += windows.some(w => w && x >= w.x && x < w.x + w.width && y >= w.y && y < w.y + w.height) ? 0 : 1;
            }
            return seen < 12;
        }
        onCountChanged: update()
        onDataChanged: update()
        Component.onCompleted: update()
        onFullScreenChanged: Qt.callLater(root.play)
        onCoveredChanged: root.showDesk()
    }

    // Changes of the settings and of the other widgets show up within a minute
    Timer {
        interval: 60000
        repeat: true
        running: root.showIss
        triggeredOnStart: true
        onTriggered: root.sharePlace()
    }

    function plan() {
        const now = Date.now();
        plannedAt = now;
        // Elements older than two weeks are minutes off
        const usable = Plasmoid.configuration.showIss && place && orbit && now - orbit.epoch < 14 * 86400000;
        passes = usable ? Orbit.passes(orbit, place, now, 36, minElevation) : [];
        tick();
    }

    function tick() {
        const now = Date.now();
        noticeBreak(now);
        measure();
        const standing = showPad ? Launches.onPad(flights, now, since) : null;
        if (standing?.id !== pad?.id) {
            pad = standing;
        }
        if (opened) {
            arrange();
        }
        if (passes.length > 0 && passes[0].end < now) {
            passes = passes.filter(p => p.end >= now);
        }
        if (now - plannedAt > 6 * 3600000) {
            plan();
            return;
        }
        const next = passes[0];
        pass = next && next.start <= now && (next.visible || !Plasmoid.configuration.onlyVisible) ? next : null;
        if (pass) {
            progress = (now - pass.start) / (pass.end - pass.start);
            bright = Orbit.view(orbit, place, now).visible;
        }
    }

    Timer {
        interval: root.pass && !(root.onDesktop && tasks.covered) ? 100 : 5000
        repeat: true
        running: true
        onTriggered: {
            // Soon after another widget got an answer, so that both play at the same time
            if (Shared.launches.answer) {
                root.shareAnswers();
            }
            root.tick();
        }
    }

    // CelesTrak asks for no more than one download in two hours; twice a day is plenty
    Timer {
        interval: 60000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            root.keepList();
            const now = Date.now();
            const shared = Shared.orbit;
            if (root.showIss && shared.time > Number(Plasmoid.configuration.orbitTime)) {
                Plasmoid.configuration.orbit = shared.text;
                Plasmoid.configuration.orbitTime = String(shared.time);
            }
            if (!root.showIss || now < shared.nextTry || now - Number(Plasmoid.configuration.orbitTime) < 12 * 3600000) {
                return;
            }
            shared.nextTry = now + 2 * 3600000;
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE) {
                    return;
                }
                if (request.status === 200 && Orbit.parse(request.responseText)) {
                    shared.text = request.responseText.trim();
                    shared.time = Date.now();
                    Plasmoid.configuration.orbit = shared.text;
                    Plasmoid.configuration.orbitTime = String(shared.time);
                } else if (request.status === 0) {
                    // No network yet
                    shared.nextTry = Date.now() + 2 * 60000;
                } else {
                    // CelesTrak asks programs to stop after an error; the known orbit is good for two weeks
                    shared.nextTry = Date.now() + 24 * 3600000;
                }
            };
            request.open("GET", "https://celestrak.org/NORAD/elements/gp.php?CATNR=25544&FORMAT=CSV");
            request.send();
        }
    }

    // The streams of the channel chosen in the settings
    Timer {
        id: channelTimer
        interval: 60000
        repeat: true
        running: root.channel !== "" && Object.values(root.shown).includes(true)
        triggeredOnStart: true
        onTriggered: {
            const now = Date.now();
            const source = root.channel;
            const shared = Shared.videos[source] ?? (Shared.videos[source] = { nextTry: 0, time: 0, list: [] });
            const save = () => Plasmoid.configuration.videos = JSON.stringify({ source: source, time: shared.time, list: shared.list });
            if (shared.time > root.videos.time) {
                save();
                return;
            }
            if (now < shared.nextTry || now < Channels.nextQuestion(root.watchable, root.videos.time, source)) {
                return;
            }
            shared.nextTry = now + 10 * 60000;
            const old = root.videos.list;
            const request = new XMLHttpRequest();
            request.onreadystatechange = () => {
                if (request.readyState !== XMLHttpRequest.DONE) {
                    return;
                }
                const feed = request.status === 200 ? Channels.parse(request.responseText, source) : null;
                if (feed) {
                    shared.list = Channels.merge(old, feed, source);
                    shared.time = Date.now();
                    // Another one may have been chosen in the meantime
                    if (source === root.channel) {
                        save();
                    }
                } else {
                    // No network yet, or YouTube does not want to answer
                    shared.nextTry = Date.now() + (request.status === 0 ? 2 : 60) * 60000;
                }
            };
            request.open("GET", Channels.feedUrl(source));
            request.send();
        }
    }
    onChannelChanged: if (channelTimer.running) {
        channelTimer.restart()
    }

    function when(ms) {
        const date = new Date(ms);
        const time = date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
        // The weekday alone is enough only for the next few days
        return date.toDateString() === new Date().toDateString() ? time
            : i18nc("@info:tooltip day and time", "%1 %2", ms - Date.now() < 6 * 86400000 ? date.toLocaleDateString(Qt.locale(), "ddd") : date.toLocaleDateString(Qt.locale(), Locale.LongFormat), time);
    }

    function flightTime(flight) {
        if (Launches.exact(flight)) {
            return when(flight.net);
        }
        // The rest is in universal time, so that "January 31" does not become February
        const date = new Date(flight.net + new Date(flight.net).getTimezoneOffset() * 60000);
        // A number would be written as "2 027"
        const year = String(date.getFullYear());
        const part = /^(Quarter|Year Half) (\d)/.exec(flight.precision);
        return ["Day", "Morning", "Afternoon"].includes(flight.precision) ? date.toLocaleDateString(Qt.locale(), Locale.LongFormat)
            : ["Week", "Month"].includes(flight.precision) ? i18nc("month and year", "%1 %2", Qt.locale().standaloneMonthName(date.getMonth()), year)
            : part?.[1] === "Quarter" ? i18nc("quarter of a year", "Q%1 %2", part[2], year)
            : part ? i18nc("half of a year", "H%1 %2", part[2], year)
            : date.toLocaleDateString(Qt.locale(), "yyyy");
    }

    toolTipMainText: Plasmoid.title
    toolTipSubText: {
        const lines = [];
        if (showIss) {
            lines.push(...issLines());
        }
        const flight = pad ?? Launches.next(flights);
        if (flight) {
            lines.push(pad ? i18n("%1 is on the pad, planned for %2", flight.name, flightTime(flight))
                : i18nc("name of the flight: planned time", "%1: %2", flight.name, flightTime(flight)));
        }
        return lines.join("\n");
    }

    function issLines() {
        if (!place) {
            return [i18n("Set your location in the settings to see the ISS")];
        }
        if (passes.length === 0) {
            return [Plasmoid.configuration.orbit === "" ? i18n("Waiting for the orbit of the ISS")
                : i18n("No ISS pass in the next day")];
        }
        const lines = [];
        const now = passes[0].start <= Date.now();
        lines.push(now ? i18n("The ISS is above you now, until %1", when(passes[0].end))
            : i18n("Next ISS pass: %1, up to %2° high", when(passes[0].start), Math.round(passes[0].maxElevation)));
        const seen = passes.find(p => p.visible);
        if (seen) {
            lines.push(seen === passes[0] ? i18n("You can see it if the sky is clear")
                : i18n("Next one you can see: %1, up to %2° high", when(seen.start), Math.round(seen.maxElevation)));
        }
        return lines;
    }
    // The system tray opens the list only for a widget that leaves this empty
    preferredRepresentation: inPanel && !inTray ? compactRepresentation : null

    // The tray has its own settings for hiding icons. Elsewhere a hidden widget takes no room in the panel but keeps running; Plasma shows it in the edit mode
    Plasmoid.status: inPanel && !inTray && Plasmoid.configuration.hideIcon && !(opened && makeRoom) && room <= 0 ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus

    compactRepresentation: MouseArea {
        // Along the panel: the icon, or the room for the rocket
        readonly property real smallest: Math.max(root.room, Plasmoid.configuration.hideIcon && root.room > 0 ? 0 : Kirigami.Units.iconSizes.small)
        readonly property real largest: root.room > 0 ? smallest : Kirigami.Units.iconSizes.medium
        Layout.minimumWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? smallest : 0
        Layout.minimumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? smallest : 0
        Layout.maximumWidth: Plasmoid.formFactor === PlasmaCore.Types.Horizontal ? largest : Infinity
        Layout.maximumHeight: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? largest : Infinity
        property bool wasExpanded: false
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded
        Iss {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height, Kirigami.Units.iconSizes.medium)
            height: width * 0.64
            bright: root.pass !== null && root.bright
            opacity: root.room > 0 ? 0 : 1
        }
    }
    fullRepresentation: Schedule {
        flights: root.watchable
        officialStream: Plasmoid.configuration.streamSource === "official"
        onWatching: root.expanded = false
        updated: Number(Plasmoid.configuration.listTime)
        anyRocket: Object.values(root.shown).includes(true)
        iss: root.showIss ? root.issLines() : []
        timeOf: root.flightTime
        inTray: root.inTray
        opened: root.expanded || (!root.inPanel && !root.listHidden)
    }

    NumberAnimation {
        id: preview
        target: flight
        property: "previewProgress"
        from: 0
        to: 1
        duration: 12000
    }

    // Draws over the whole panel but takes no mouse input
    Item {
        id: flight

        property real previewProgress: 0
        readonly property bool previewing: preview.running
        readonly property real position: previewing ? previewProgress : root.progress
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real thickness: vertical ? width : height
        readonly property real length: vertical ? height : width
        // A high pass goes through the middle, a low one nearer to the edge
        readonly property real aside: {
            if (previewing || !root.pass) {
                return 0;
            }
            const side = vertical ? Math.sin(root.pass.azimuth * Math.PI / 180) : -Math.cos(root.pass.azimuth * Math.PI / 180);
            return (side < 0 ? -1 : 1) * 0.2 * (1 - root.pass.maxElevation / 90);
        }

        parent: root.panelItem ?? root
        anchors.fill: parent
        z: Plasmoid.configuration.inFront ? 1000 : -1
        visible: root.panelItem !== null && (previewing || root.pass !== null)
        clip: true

        Iss {
            readonly property real along: flight.position * (flight.length + 2 * width) - width
            width: Math.max(18, Math.min(56, flight.thickness * 0.34)) * Plasmoid.configuration.size / 100
            height: width * 0.64
            // The ISS always flies from the west to the east, so to the right; upwards in a vertical panel
            x: (flight.vertical ? flight.width * (0.5 + flight.aside) : along) - width / 2
            y: (flight.vertical ? flight.height - along : flight.height * (0.5 + flight.aside)) - height / 2
            rotation: flight.vertical ? 0 : 90
            bright: flight.previewing || root.bright
        }
    }

    SequentialAnimation {
        id: show
        PauseAnimation { id: opening }
        NumberAnimation {
            target: starship
            property: "progress"
            to: 1
            duration: starship.duration * 1000 * (1 - starship.progress)
        }
        onFinished: Qt.callLater(root.play)
    }

    Rocket {
        id: starship
        property real progress: 0
        property real start: 0
        onProgressChanged: root.arrange()
        // The rocket waits on the pad between the animations
        readonly property bool waiting: !show.running && root.pad !== null && !root.crowded
        parent: root.panelItem ?? root
        // Its geometry is set by arrange(); it needs the thickness even before that
        width: root.panelItem?.width ?? 0
        height: root.panelItem?.height ?? 0
        z: Plasmoid.configuration.inFront ? 1000 : -1
        clip: true
        // On the pad it shows up when the room is ready
        opacity: waiting && root.makeRoom && root.room < root.wantedRoom * 0.98 ? 0 : 1
        Behavior on opacity {
            enabled: starship.waiting
            NumberAnimation { duration: 900 }
        }
        visible: root.panelItem !== null && (show.running || waiting)
        vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        size: Plasmoid.configuration.starshipSize / 100
        backdrop: root.makeRoom
        standing: waiting
        padKind: root.pad?.kind ?? "starship"
        t: waiting ? 0 : progress * duration
    }

    NumberAnimation {
        id: deskShow
        target: desk
        property: "progress"
        to: 1
    }
    Timer {
        id: deskEnd
        onTriggered: {
            root.endDesk();
            root.play();
        }
    }

    // Exists only while it plays
    Loader {
        id: desk
        property real progress: 0
        property bool playing: false
        property string act: "falconLaunch"
        property bool late: false
        // The rocket waits on the pad between the animations
        readonly property bool waiting: root.onDesktop && root.deskStart === 0 && root.pad !== null
        parent: root.deskItem ?? root
        anchors.fill: parent
        // Over the wallpaper, under everything else
        z: -1
        active: playing || waiting
        sourceComponent: Flight {
            act: desk.playing ? desk.act : (root.pad?.kind ?? "falcon") + "Launch"
            late: desk.playing && desk.late
            standing: !desk.playing
            size: Plasmoid.configuration.starshipSize / 100
            // The desktop goes on under the panels
            covered: root.deskCovered
            t: standing ? 1.6 : start + desk.progress * (duration - start)
        }
    }

    // What the panel covers at the bottom of the desktop
    readonly property real deskCovered: {
        const free = deskItem?.availableScreenRect;
        return free && free.height > 0 ? Math.max(0, deskItem.height - free.y - free.height) : 0;
    }
    Loader {
        parent: root.deskItem ?? root
        anchors.fill: parent
        z: -1
        active: root.deskItem !== null && (preview.running || (root.pass !== null && !tasks.covered))
        sourceComponent: DeskIss {
            position: flight.position
            maxElevation: flight.previewing ? 60 : root.pass?.maxElevation ?? 60
            bright: flight.previewing || root.bright
            size: Plasmoid.configuration.size / 100
            covered: root.deskCovered
        }
    }

    // Plasma has no API for drawing over a panel, so find the panel's own item among the parents:
    // it is the nearest one that belongs to another plasmoid, the panel itself. The system tray in
    // between does not count, and its icons behind the arrow are in a window that hangs on the panel.
    function findPanel() {
        let item = inPanel || onDesktop ? root.parent : null;
        while (item) {
            if (item.plasmoid && item.plasmoid !== root.plasmoid && !/systemtray/.test(item.plasmoid.pluginName)) {
                break;
            }
            if (onDesktop && item.applet === root) {
                deskFrame = item;
            }
            item = item.parent ?? item.Window.window?.visualParent ?? null;
        }
        if (onDesktop) {
            deskItem = item;
            return deskItem !== null;
        }
        // An icon that moves behind the arrow of the tray has no window until the tray opens; the panel
        // is still the same
        if (item || !inTray) {
            panelItem = item;
        }
        return panelItem !== null;
    }

    // Behind the arrow the panel is not known before the tray opens for the first time
    onParentChanged: if (inTray && panelItem === null) Qt.callLater(findPanel)

    Timer {
        property int tries: 0
        interval: 500
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (root.findPanel() || ++tries > 20) {
                stop();
                root.play();
            }
        }
    }

    // The system tray is a containment of its own inside the panel: the only kind of plasmoid
    // that has other widgets in it
    function findTrays(item, found) {
        if (item !== panelItem && item.plasmoid?.applets !== undefined) {
            found.push(item);
            return found;
        }
        for (const child of item.children) {
            findTrays(child, found);
        }
        return found;
    }

    Timer {
        property int tries: 0
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: root.panelItem !== null && root.weatherControl === null && Plasmoid.configuration.placeFromWeather && tries < 20
        onTriggered: {
            ++tries;
            for (const containment of [root.panelItem, ...root.findTrays(root.panelItem, [])]) {
                for (const applet of containment.plasmoid.applets ?? []) {
                    if (applet?.pluginName === "org.kde.plasma.weather") {
                        const item = containment.itemFor?.(applet);
                        root.weatherControl = Array.from(item?.data ?? []).find(o => String(o).startsWith("ForecastControl")) ?? null;
                    }
                }
            }
        }
    }
}
