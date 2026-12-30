# Panel Liftoff

A KDE Plasma 6 widget that plays real rocket launches and landings in your panel, and lets
the International Space Station fly through it when it is above you.

![Launches, landings, a catch by a helicopter and an explosion](images/launches.gif)

- **Rockets**: Starship, Falcon 9, Falcon Heavy, New Glenn, SLS and Electron
- **Landings**: on land, on a drone ship, in the arms of the tower, on a parachute, or not at all
- **ISS**: crosses the panel for as long as it really crosses your sky
- **List of the next launches**: click the icon, in the panel or in the system tray

![Each rocket in its own panel](images/hero.png)

## How it works

The launch plays a few minutes after the real one, as soon as the database says that it flew,
and each landing when its result is known. It is not a live broadcast.

The rocket flies over the icons and does not move them. If you prefer, the widget makes some
room for it in the panel and gives it back afterwards.

In a vertical panel the rockets fly up. In a horizontal one the whole scene lies on its
side and they fly along the panel, towards its longer part.

![A vertical and a horizontal panel](images/desktop.png)

All rockets have one scale, so a small one looks small. Only Electron and Falcon are drawn
a little thicker, and the camera moves closer for the parachute and the helicopter.

![The rockets next to each other](images/sizes.png)

A failed launch or landing plays too.

![Explosions, the escape of the crew capsule and a dropped booster](images/failures.png)

## Settings

![Settings](images/settings.png)

- which rockets to show; Starlink flights of Falcon 9 are left out by default
- the rocket waiting on its pad from 15 minutes before the launch, off by default
- a preview of every animation
- the place for which the ISS passes are calculated; the rockets do not need it. By default it is the weather station set in Plasma's Weather Report widget, not your own location; that widget has to be in the same panel or its system tray. You can turn this off and type in latitude and longitude instead. With no place set, only the ISS does not fly
- all ISS passes, or only those that you can see in the sky
- size of the ISS and of the rockets
- make room in the panel for the rocket, off by default; turn it on to get the sky and the sea too, as in the pictures
- in front of the icons or behind them
- hide the widget's own icon; it shows up again in the panel's edit mode

Rockets wait while a fullscreen window covers the monitor with the panel.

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

Thanks to both for keeping the data open.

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

- Tested on Plasma 6.8.
- Panels thinner than about 40 px work, but Electron is only a few pixels long there.
- Plasma has no official way to draw over a whole panel. The widget finds the panel among
  its parent items, so a future Plasma version may break it.
- The times and results are only as good as the database.

## Changing the shader

The explosions are drawn by `shaders/blast.frag`. After editing it run `./build-shaders.sh`,
which needs `qsb` from Qt Shader Tools (`qt6-shadertools` on Arch).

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
