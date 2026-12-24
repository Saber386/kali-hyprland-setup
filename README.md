# Kali Hyprland setup

Kali Linux · Hyprland 0.57 (Lua config) · Waybar · rofi · kitty · zsh — set up for a cybersecurity workflow.

| Path | What |
|---|---|
| `.config/hypr/` | Hyprland modular Lua config (`hyprland.lua` + `modules/`), hyprlock, hypridle |
| `.config/waybar/` | Bar config, glass stylesheet, themes, custom modules |
| `.config/theme-switcher/` | Palette switcher (`Super+T`) |
| `.config/rofi`, `.config/kitty` | Launcher and terminal |
| `.local/bin/` | Helpers: `engage` (pentest workspace + tmux), `waybar-watchdog`, wallpaper/screenshot tools |
| `system-setup.sh`, `system-setup-part2.sh` | Optional sudo scripts: zram, tlp, ufw, auditd (part 1); per-package tools + KVM (part 2, `light` mode skips ghidra/KVM) |

```sh
git clone <this repo> ~/dotfiles && cd ~/dotfiles && ./install.sh
```
Wallpapers and personal files are intentionally not included.

## My Corner
A private, passphrase-protected space on my desktop for clearing my head. It is mine alone, so its code is not included in this repo.

- **What it does:** a vent pad with mood tracking, past entries, a to-do list, wins and gratitude, ongoing secret projects, cybersecurity notes, other security-related work, philosophical knowledge, and the behaviour patterns of different people and how I perceive them.
- **How it works:** a keyboard shortcut opens it and a passphrase unlocks it. Everything saved is encrypted and stays on the local machine, and it locks itself after 3 minutes of inactivity.

## Winter theme ❄

- **Live snow overlay** (`.config/quickshell/snow`, `.local/bin/snow-toggle`): GPU particle snow above every window, click-through. `SUPER+ALT+N` toggles, `SUPER+ALT+=` / `SUPER+ALT+-` change the intensity (5 levels).
- **Santa hat on the Kali logo**: `.config/fastfetch/kali-santa.txt` is used by `config.jsonc`.
- `wallpapers/gen_winter_cabin.py` draws an animated snowy cabin loop (Python + Pillow + ffmpeg). Photo wallpapers are not stored in this repo.

## Control panel

Phone-style quick settings (`.config/quickshell/controlpanel`, Quickshell). Hover or click the button at the far right of Waybar, or press `SUPER+A`. The `mode` file switches between `top` (drop-down) and `side` (sheet). The night-light tile appears when `hyprsunset` is installed.

## Cursor

The config uses the `macOS` cursor theme, which is not stored here. Extract `macOS.tar.xz` from [ful1e5/apple_cursor](https://github.com/ful1e5/apple_cursor/releases) into `~/.icons/`.
