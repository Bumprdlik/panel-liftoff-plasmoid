# Panel Liftoff

A KDE Plasma 6 widget that plays real rocket launches and landings in your panel or over your
desktop, and lets the International Space Station fly by when it is above you.

![Launches, landings, a catch by a helicopter and an explosion](images/launches.gif)

- **Rockets**: Starship, Falcon 9, Falcon Heavy, New Glenn, SLS and Electron, and from the rest of the
  world Long March, Ariane 6, H3 and LVM3
- **Landings**: on land, on a drone ship, in the arms of the tower, on a parachute, or not at all
- **ISS**: crosses the panel for as long as it really crosses your sky
- **On the desktop**: whole flights over the wallpaper, with a camera that follows the rocket
- **List of the next launches**: click the icon, in the panel or in the system tray, and click a
  launch to watch it in the browser

![Each rocket in its own panel](images/hero.png)

## How it works

The launch plays a few minutes after the real one, as soon as the database says that it flew,
and each landing when its result is known. It is not a live broadcast.

The rocket flies over the icons and does not move them. If you prefer, the widget makes some
room for it in the panel and gives it back afterwards.

In a vertical panel the rockets fly up. In a horizontal one the whole scene lies on its
side and they fly along the panel, towards its longer part.

![A vertical and a horizontal panel](images/desktop.png)

All rockets have one scale, so a small one looks small. Only Electron, Falcon and the thin Long Marches
are drawn a little thicker, and the camera moves closer for the parachute and the helicopter.

![The rockets next to each other](images/sizes.png)

Long March has eight looks for its many versions, from the old ones with their orange smoke to the crewed 2F
with its escape tower. The small Long March 11 and the rockets of the private Chinese companies are left out.
Long March, Ariane 6, H3 and LVM3 only take off here; if one of them tries to land, that does not play.

![Long March, Ariane 6, H3 and LVM3 next to each other](images/more-rockets.png)

A failed launch or landing plays too. If the computer was off or asleep, only what you can still
catch is played, not the flights you missed.

![Explosions, the escape of the crew capsule and a dropped booster](images/failures.png)

## On the desktop

![A Falcon 9 and a Starship taking off, a booster caught by the tower and a landing on a drone ship](images/flight.png)

Add the widget to the desktop and the same launches and landings, explosions and the ISS play over
the wallpaper, under your icons and widgets, at the same moment as in the panel. A launch takes
longer there, because the camera goes with the rocket.

- The widget itself is hidden, only the flights are seen. To get to its settings, right-click the
  desktop and enter the edit mode; it shows up there. You can turn on the list of launches in them.
- If you had the list on the desktop before version 1.2, it stays there.
- The rocket waits on the pad from 15 minutes before the launch; this can be turned off.
- The flight goes on under windows. While they cover the desktop, nothing is drawn.
- The widget on the desktop has its own settings, but it shares the downloads with the one in the panel.

## Settings

![Settings](images/settings.png)

- which rockets to show; Starlink flights of Falcon 9 are left out by default
- the rocket waiting on its pad from 15 minutes before the launch, off by default in the panel
- which stream a click on a launch opens
- a preview of every animation
- the place for which the ISS passes are calculated; the rockets do not need it. By default it is the weather station set in Plasma's Weather Report widget, not your own location; that widget has to be in the same panel or its system tray. You can turn this off and type in latitude and longitude instead. With no place set, only the ISS does not fly
- all ISS passes, or only those that you can see in the sky
- size of the ISS and of the rockets
- make room in the panel for the rocket, off by default; turn it on to get the sky and the sea too, as in the pictures
- in front of the icons or behind them
- hide the widget's own icon; it shows up again in the panel's edit mode

In the panel, rockets wait while a fullscreen window covers its monitor.

## In the system tray

Right-click the arrow of the system tray → Configure System Tray… → Entries, and turn on
"Panel Liftoff". Then remove it from the panel, or everything plays twice. The rockets still
fly through the whole panel. The widget in the tray has its own settings.

Keep the icon visible: when it is set to be always hidden behind the arrow, nothing plays
until you open the tray for the first time after logging in. Making room in the panel does
not work from the tray.

## The list

![The list of the next launches, open from the system tray](images/list.png)

It shows the launches of this and the next month and the next one of each rocket, as
precisely as their time is known. It uses what the widget downloads for the animations anyway, so it
adds no connections.

A launch with a play icon can be watched: click it and the stream opens in your browser. The icon
shows up about an hour before the launch. In the settings you can choose which stream it is:

- **Automatic**: the best one that needs no account
- **Official**: the one of the company itself, even if it is only on X
- a YouTube channel with commentary in another language: **Kosmonautix** (Czech),
  **Senkrechtstarter** (German, mostly Starship), **Frontera Espacial** (Spanish), **UFOTINIK**
  (French) or **SpaceToday** (Portuguese). When the channel does not stream the launch, or the widget
  is not sure, the automatic one opens. These channels have nothing to do with this widget.

## Internet and privacy

The widget has no account, key or tracking of its own. It connects to two free services:

- **[Launch Library 2](https://thespacedevs.com/llapi)** by The Space Devs for the launches,
  usually about ten times a day. It allows 15 questions an hour from one address.
- **[CelesTrak](https://celestrak.org)** for the orbit of the ISS, twice a day.

Only when you choose a YouTube channel as the source of the streams, such as Kosmonautix in Czech or
Frontera Espacial in Spanish, it also downloads the public list of videos of that channel, a few times
a day and before each launch.

They see your IP address, as any website does. Your location is never sent; the passes of
the ISS are computed on your computer. With the ISS and all rockets turned off the widget
does not connect anywhere.

Thanks to all of them for keeping the data open.

## Install

From this repository:

```
git clone https://github.com/Bumprdlik/panel-liftoff-plasmoid
cd panel-liftoff-plasmoid
./install.sh
```

The script links the widget into `~/.local/share/plasma/plasmoids`, so keep the cloned
folder. Then right-click a panel → Add or Manage Widgets…, and drag "Panel Liftoff" into
the panel, or turn it on in the system tray.

After an update, log out and back in, or run `systemctl --user restart plasma-plasmashell`.
Until then Plasma keeps running the old version.

## Good to know

- Tested on Plasma 6.8 with an NVIDIA graphics card. If something looks wrong on yours, please
  [open an issue](https://github.com/Bumprdlik/panel-liftoff-plasmoid/issues).
- Panels thinner than about 40 px work, but Electron is only a few pixels long there.
- Plasma has no official way to draw over a whole panel or desktop. The widget finds them among
  its parent items, so a future Plasma version may break it.
- The times and results are only as good as the database. Chinese launches often appear in it only a few
  days ahead, and their result may come an hour later.

## Changing the shaders

The explosions, smoke, flames, clouds and waves are drawn by the shaders in `shaders/`. After editing
them run `./build-shaders.sh`, which needs `qsb` from Qt Shader Tools (`qt6-shadertools` on Arch).

## Translations

English, Chinese (simplified), Czech, Esperanto, French, German, Japanese, Polish, Portuguese and Spanish. Except for English and Czech
no native speaker has checked them yet, so corrections are welcome: edit the file of your language in
`po/`, run `./build-translations.sh` (it needs gettext) and open a pull request. The script also says
how to start a new language.

## Support

If you like it, you can [buy me a coffee on Ko-fi](https://ko-fi.com/bumprdlik). The widget stays free either way.

## License

GPL-2.0-or-later, see [LICENSE](LICENSE).

This is a fan project, not affiliated with SpaceX, Blue Origin, Rocket Lab, NASA, The Space
Devs or CelesTrak.
