<div align="center">

# Kali Hyprland · Winter Cabin

**A cozy, glassy Hyprland desktop that still means business.**
Phone-style quick settings, live snowfall and a security workflow, on Kali Linux.

![Kali](https://img.shields.io/badge/Kali-Linux-557C94?logo=kalilinux&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57%20Lua-00AAAE?logo=hyprland&logoColor=white)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-41CD52?logo=qt&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-native-FFBC00?logo=wayland&logoColor=black)

[Screenshots](#screenshots) · [Features](#features) · [Install](#install) · [Shortcuts](#shortcuts)

<img src="screenshots/panel.jpg" alt="Desktop with the control panel open" width="100%">

*If this setup gives you ideas, a star helps other people find it.*

</div>

## Screenshots

| Desktop | Clipboard history |
|:---:|:---:|
| <img src="screenshots/desktop.jpg" alt="Desktop with fastfetch"> | <img src="screenshots/clipboard.jpg" alt="Clipboard picker"> |
| **App launcher** | **Power menu** |
| <img src="screenshots/launcher.jpg" alt="Rofi app launcher"> | <img src="screenshots/power.jpg" alt="Power menu"> |

### The desktop

<img src="screenshots/home.jpg" alt="Clean desktop with aurora wallpaper and live snow" width="100%">

### The dock and app grid

<img src="screenshots/dock.gif" alt="The dock sliding up, then the full-screen app grid with its Kali tools tab" width="100%">

### Wallpaper selector (`SUPER + W`)

<img src="screenshots/wallpaper-selector.jpg" alt="Wallpaper selector" width="100%">

### Wallpaper collection

<img src="screenshots/wallpapers.jpg" alt="The twenty wallpapers in rotation" width="100%">

The wallpapers belong to their respective artists. This is a preview only; the image files are not included in the repo.

## Features

- **Control panel.** Hover or click the top-right button, like pulling down your phone's quick settings: Wi-Fi, Bluetooth, silent, airplane, mic, keep-awake, capture, record, snow, brightness, volume and media. Midnight glass with fireplace amber.
- **Mac-style dock.** Slides up from the bottom centre, icons grow under the pointer, names pop up. An empty workspace shows just a glimpse of it. Pinned apps, your last three others, and a dot under anything open.
- **All apps.** The `...` at the end of the dock opens a full-screen app grid with search. Kali tools get their own tab.
- **Live snowfall.** GPU particles above every window, fully click-through, five intensity levels. Pauses on battery and behind fullscreen windows.
- **Clipboard with previews.** Image thumbnails, link / number / text labels, search, and `Shift+Delete` to remove an entry.
- **Colours from your wallpaper.** `wallpal` recolours the bar, launcher, terminal, borders and lock screen.
- **Glass popups.** Calendar, volume, battery, RAM, Wi-Fi, Bluetooth and a media card from the bar.
- **Laptop + monitor aware.** Workspaces split across screens, lid handling, external brightness over DDC.
- **Built for security work.** `engage <name> [target]` creates an engagement folder (recon, scans, loot, notes, report) and opens a tmux session in it.

## Install

> Made for **Kali Linux with Hyprland 0.57+**. Read the scripts first; this is one person's machine, shared.

**1. Packages**

```sh
sudo apt install hyprland hyprlock hypridle hyprpaper hyprpicker hyprpolkitagent waybar rofi kitty \
  quickshell qml6-module-qtquick-particles qml6-module-qtquick-effects fonts-adwaita-sans sway-notification-center wlogout cliphist wl-clipboard \
  grim slurp swappy wf-recorder brightnessctl ddcutil playerctl wireplumber pulseaudio-utils \
  network-manager-gnome blueman udiskie thunar pavucontrol nwg-look btop fastfetch libnotify-bin \
  python3-gi python3-pil gir1.2-gtklayershell-0.1 papirus-icon-theme
```

Also install a [JetBrainsMono Nerd Font](https://www.nerdfonts.com/font-downloads).

**2. Dotfiles**

```sh
git clone https://github.com/Saber386/kali-hyprland-setup.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

Anything it overwrites (including `.zshrc`) is backed up to `~/.dotfiles-backup/`.

**3. Finishing touches**

- **Wallpaper:** none are bundled. Put images in `~/Pictures/Wallpapers`, then run `~/.local/bin/wallpaper-set <image>`. Animated wallpapers also need [mpvpaper](https://github.com/GhostNaN/mpvpaper).
- **Wallpaper gallery** (`SUPER+W`): clone [hyprquickpaper](https://github.com/ujjalsigdel/hyprquickpaper) into `~/.config/quickshell/hyprquickpaper`.
- **Cursor:** extract `macOS.tar.xz` from [apple_cursor](https://github.com/ful1e5/apple_cursor/releases) into `~/.icons/`.
- **Night light:** install `hyprsunset` and its tile appears in the panel.
- **Dock:** change the pinned apps at the top of `.config/quickshell/dock/shell.qml`. The WhatsApp one expects WhatsApp Web installed as an app from Brave. To keep the dock always visible: `qs -c dock ipc call dock always` (`auto` to undo).
- **Your hardware:** edit `modules/monitors.lua` for your screens, and replace `/home/saber` in `modules/keybinds.lua` and the wlogout styles.

## Optional: Obsidra file manager

`SUPER + E` opens Thunar by default. To switch to [Obsidra](https://github.com/maremon7415/obsidra), a Rust and GTK 4 file manager, run this after `install.sh`:

```sh
./optional-obsidra.sh            # install and make it the default
./optional-obsidra.sh --remove   # go back to Thunar
```

Folders organised with colour tags (demo files):

<img src="screenshots/obsidra.jpg" alt="Obsidra showing folders marked with colour tags" width="100%">

| Colour | Folder |
|---|---|
| Red | `Documents/Personal` |
| Orange | `Documents/Security-Reports` |
| Yellow | `Documents/Notes` |
| Green | `Documents/Career` |
| Blue | `Documents/College` |
| Gray | `Archive/Config-Backups` |

To tag something, right-click it and pick a colour. The script does not move or tag your files.

Advantages, as described by the Obsidra project:

- Built-in viewers for PDFs, office documents, images, audio and video
- Opens archives like folders
- Colour tags, tabs, split view and a terminal panel
- Shows Git branch and changes
- Fast search, disk usage map and duplicate finder
- No account and no telemetry

It is an early release (0.3.1), so keep Thunar installed. The script downloads a pinned AppImage and checks its SHA-256. With fractional display scaling it may log a `gdk_monitor_set_scale` warning.

## Shortcuts

| Keys | Action |
|---|---|
| `SUPER + A` | Control panel |
| `SUPER + D` | App launcher |
| `SUPER + W` | Wallpaper selector |
| `SUPER + V` | Clipboard history |
| `SUPER + M` | Media player card |
| `SUPER + .` | Emoji picker |
| `SUPER + RETURN` / `B` / `E` | Terminal / browser / files ([Obsidra optional](#optional-obsidra-file-manager)) |
| `SUPER + Q` | Close window |
| `SUPER + 1…0` (`+ SHIFT`) | Switch (move window to) workspace |
| `SUPER + N` / `U` | Wi-Fi card / RAM popup |
| `SUPER + SHIFT + S` / `PRINT` | Screenshot region / full screen |
| `SUPER + ALT + S` | Screenshot and annotate |
| `SUPER + R` (`+ SHIFT`) | Record region (full screen), again to stop |
| `SUPER + ALT + ← → R` | Previous / next / random wallpaper |
| `SUPER + ALT + N` / `=` / `-` | Snow toggle / more / less |
| `SUPER + L` / `SUPER + SHIFT + P` | Lock / power menu |

## Layout

| Path | What |
|---|---|
| `.config/hypr/` | Modular Lua config (`hyprland.lua` + `modules/`), hyprlock, hypridle |
| `.config/quickshell/` | Control panel, dock, app grid and snow overlay |
| `.config/waybar/` | Bar, glass stylesheet, custom modules |
| `.config/rofi`, `swaync`, `wlogout` | Launcher, notifications, power menu |
| `.config/wallpal/` | Wallpaper-to-palette templates |
| `.local/bin/` | Popups, wallpaper, screenshot, recording and `engage` helpers |
| `system-setup*.sh` | Optional sudo scripts: zram, TLP, firewall, auditd, security tools, KVM |

## My Corner

A private, passphrase-protected space on my desktop for clearing my head. It is mine alone, so its code is not in this repo.

- **What it does:** a vent pad with mood tracking, past entries, a to-do list, wins and gratitude, ongoing secret projects, cybersecurity notes, other security-related work, philosophical knowledge, and the behaviour patterns of different people and how I perceive them.
- **How it works:** a keyboard shortcut opens it and a passphrase unlocks it. Everything saved is encrypted and stays on the local machine, and it locks itself after 3 minutes of inactivity.

<div align="center">

**Stay warm, hack responsibly.**

</div>
