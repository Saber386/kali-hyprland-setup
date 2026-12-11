# Kali Hyprland setup

Kali Linux · Hyprland 0.57 (Lua config) · Waybar · rofi · kitty · zsh — set up for a cybersecurity workflow.

| Path | What |
|---|---|
| `.config/hypr/` | Hyprland modular Lua config (`hyprland.lua` + `modules/`), hyprlock, hypridle |
| `.config/waybar/` | Bar config, glass stylesheet, themes, custom modules |
| `.config/theme-switcher/` | Palette switcher (`Super+T`) |
| `.config/rofi`, `.config/kitty` | Launcher and terminal |
| `.local/bin/` | Helpers: `engage` (pentest workspace + tmux), `waybar-watchdog`, wallpaper/screenshot tools |
| `system-setup.sh` | Optional sudo script: zram, tlp, ufw, auditd, KVM, security tooling |

```sh
git clone <this repo> ~/dotfiles && cd ~/dotfiles && ./install.sh
```
Wallpapers and personal files are intentionally not included.
