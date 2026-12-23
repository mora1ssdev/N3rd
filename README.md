# N3rd

A simple yet "beautiful" Nord-themed Hyprland configuration.

## Install

> Requires Hyprland 0.55+ with the Lua config. Hyprland 0.57+ no longer reads `hyprland.conf` at all.

```sh
git clone <this repo> N3rd && cd N3rd
./install.sh            # asks before doing anything
./install.sh --yes      # no confirmation
./install.sh --dry-run  # show what would be done
./install.sh --no-wallpapers
```

The installer copies `.config/*` into `~/.config`, the wallpapers into
`~/Pictures/wallpapers`, and backs up anything it would overwrite to
`~/.local/share/n3rd/backups/<timestamp>/`. A legacy `hyprland.conf` is backed up
and removed, since Hyprland ignores it when `hyprland.lua` exists.

The Hyprland configuration lives in `.config/hypr/hyprland.lua`. The monitor,
tablet and mouse lines are the original author's hardware - adjust them to your
own setup (check `hyprctl monitors all` and `hyprctl devices`).

## Screenshots

![ops...](screenshots/s1.png)
![ops...](screenshots/s2.png)
![ops...](screenshots/s3.png)
![ops...](screenshots/s4.png)
![ops...](screenshots/s5.png)

## wallpapers
[wallhaven](https://wallhaven.cc/)'s wallpapers recolored with [palettum](https://github.com/arrowpc/palettum)
