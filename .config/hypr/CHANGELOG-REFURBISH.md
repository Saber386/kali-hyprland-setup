# Hyprland refurbish changelog

(Work in progress: sections are added as each phase lands.)

## Wallpaper/theme pipeline fix

### Root causes
1. **Stacked wallpapers**: the `SUPER+W` quickshell gallery (`hyprquickpaper`) was set to `wallpaper_tool: "swaybg"`. Every pick started a swaybg layer on top of the image hyprpaper was still showing (it only killed mpvpaper/swaybg, never hyprpaper). Its `hyprctl hyprpaper preload` call is also invalid on hyprpaper 0.8.5.
2. **Theme not following**: the gallery's `post_apply` ran an old `update-clock-theme.py` and never the palette step.
3. **hyprpaper 0.8.5 IPC** only has `wallpaper` and `listactive`. `preload`, `unload` and `listloaded` are rejected: it manages textures itself. So "unload" is done by pre-cropping and, for video, stopping hyprpaper.

### Flow (single entry point: `~/.config/hypr/scripts/wallpaper.sh <file>`)
`flock` (queued, 30 s) -> stop other renderers and wait until gone -> still: cover-crop to the panel's native size into `~/.cache/wallpaper/current-{a,b}.jpg` and set via `hyprctl hyprpaper wallpaper "<mon>,<file>,cover"` (video: stop hyprpaper, start `mpvpaper -p -o "no-audio loop hwdec=auto panscan=1.0 framedrop=vo cache=no"`; one ffmpeg frame for the palette) -> `wallpal <image>` -> reload: `hyprctl reload`, `pkill -SIGUSR2 waybar`, `kill -SIGUSR1` kitty, `swaync-client -rs`. No watcher daemons. rofi/hyprlock/media popup read their generated colour files at launch.

Entry points: `SUPER+W` (gallery), `SUPER+ALT+W` (rofi picker), `SUPER+ALT+V` (still/video toggle) all end in `wallpaper.sh`. `~/.local/bin/wallpaper-set` is now a one-line wrapper.

### Palette
Wallust is not installed on this machine and was ruled out (no cargo build), so the agreed `wallpal` (Pillow) generates the palette. Added: `check_contrast` equivalent (every colour lifted to >=4.5:1 against the dark background, foreground >=7:1) and an adaptive `glass` opacity (0.55-0.88, darker glass behind bright wallpapers). Always a dark palette.

### Workspaces
Waybar `hyprland/workspaces` shows `{id}`; inactive dimmed, active = accent pill. No keybinds changed.

### Files
- Created: `hypr/scripts/wallpaper.sh`, `~/.cache/wallpaper/` (runtime)
- Modified: `~/.local/bin/wallpaper-set` (wrapper), `~/.local/bin/wallpal` (contrast + glass), `~/.config/wallpal/templates/{waybar,swaync}.css`, `~/.config/waybar/{config,style.css}`, `~/.config/quickshell/hyprquickpaper/config.json` (custom_command -> wallpaper.sh, post_apply cleared), `.../hyprquickpaper/commands.sh` (custom_command also handles videos)

### Verified
Bright/dark/colourful stills: exactly one renderer each time, accent changed orange -> cyan -> indigo, text readable. Video -> still -> video, three simultaneous switches, and the gallery path each leave exactly one renderer. `hyprctl configerrors` clean. A bug found while testing (mpvpaper inheriting the lock fd, causing "busy" forever) is fixed with `9>&-`.

### RAM (hyprpaper RSS, fresh start)
Before: ~134 MB (4072x2280 source). After: ~134 MB with the 1920x1200 crop, ~144 MB after 6 rapid switches. Pre-cropping did not reduce it: that is hyprpaper's own floor, not the image. mpvpaper (video mode) is ~227 MB, which is why video pauses off-screen (`-p`) and on battery/fullscreen/gamemode (`wallpaper-guard`).

## Media card + launcher redesign

### Media popup (SUPER+M, unchanged key)
- `~/.config/media-popup/media.py` rebuilt as one cairo-drawn 440x200 card (radius 28): blurred album-art background (Pillow GaussianBlur once per track, cached in `~/.cache/media-popup/`) with a dark gradient, output device name (pactl) + speaker glyph, player icon + "Title • Artist" ellipsized, Android-13-style wavy progress with round knob (wave animates only while playing, flattens when paused; click/drag to seek), elapsed/total times, five circular controls (shuffle, previous, play/pause, next, like). Accent = dominant vibrant colour of the art (Pillow quantize), falling back to the wallpaper accent. The waveform visualizer and cava are removed (cava.conf is now unused).
- Updates come from MPRIS D-Bus signals (PropertiesChanged, Seeked, NameOwnerChanged); no polling. The only timers: a 1 s position sync and a 24 fps animation tick, both registered only while the card is visible (and playing) and removed on hide/close.
- **Spawn model chosen: (a) spawn on SUPER+M, exit on close.** Measured: (a) 0 KB idle, ~82 MB open, ~360 ms to appear; (b) persistent hidden instance: ~75-81 MB idle, ~100 ms to appear. Old popup: ~91 MB open (plus a cava process). `MEDIA_POPUP_PERSIST=1` / `--hidden` still gives (b).
- Static layer (art, text, buttons) is cached in an offscreen surface; only the wave/time row redraws per frame. CPU while visible and playing: ~17% of a core before caching, ~7-8% after; ~3% paused.
- "Like" is stored locally in `~/.local/share/media-popup/liked.json`: MPRIS has no like command, so it does not touch Spotify.
- Toggle protocol (pidfile + SIGUSR1) and `~/.local/bin/media-popup-toggle` unchanged except the move call, fixed earlier for Lua dispatch.

### Window rule (modules/rules.lua), Hyprland 0.57.2 Lua syntax
| | Old | New |
|---|---|---|
| match | `title = "^Media Popup$"` | same |
| effects | `float`, `pin` | `float`, `pin`, `size = "440 200"`, `move = "(monitor_w-window_w)/2 48"`, `rounding = 28`, `border_size = 0`, `animation = "slide top"` |
Verified: opens at x=680, y=48 with no script help. Per-window animation duration cannot be set by a rule; the slide uses the global `windowsIn` speed.

### Launcher (SUPER+D, SUPER+V; new SUPER+PERIOD)
- wofi was the launcher (confirmed); replaced by rofi 2.0.0 (native Wayland). SUPER+D now runs `pkill -x rofi || rofi -show drun` (second press closes it). SUPER+V runs `~/.local/bin/rofi-clip` (cliphist picker). New free bind SUPER+PERIOD runs `~/.local/bin/rofi-emoji` (list built once from Python unicodedata; no extra package).
- Theme: `~/.config/rofi/glass.rasi` (640 px glass panel, radius 20, search bar with icon, 5-column grid, 52 px Papirus-Dark icons, soft accent pill selection), `list.rasi` (shared by clipboard, emoji and wallpaper picker), `config.rasi` (drun, fuzzy/fzf, history on, actions hidden). Colours come from `~/.config/rofi/wallpal-colors.rasi`, regenerated on every wallpaper switch. The power menu (wlogout) uses the same palette.
- Layer rule: `namespace = "rofi"`, `blur = true`, `ignore_alpha = 0.25`, `animation = "popin 88%"`.
- Open time (layer visible): ~65-70 ms.

### Files
Created: `~/.config/rofi/{config,glass,list}.rasi`, `~/.local/bin/{rofi-emoji,rofi-clip}`. Modified: `modules/keybinds.lua` (D, V commands; PERIOD added), `modules/rules.lua`, `~/.config/media-popup/media.py`, `~/.config/wallpal/templates/rofi.rasi`, `~/.local/bin/wallpal` (`glass_hex`), `~/.local/bin/wallpaper-pick`. Backups: `media.py.before-card`, `media.py.before-waves`.
### Packages
None removed. wofi is still installed because `hyprland.fallback.conf` (the recovery config) uses it. `sudo apt remove wofi` is safe only if you point the fallback at rofi first.

## Clipboard + screenshots

- **SUPER+V** (`~/.local/bin/rofi-clip`): shows the 10 most recent clipboard items (images labelled `image WxH · size`); picking one makes it the clipboard, then Ctrl+V pastes. Pressing SUPER+V again closes it. History is capped at 100 items (`cliphist -max-items 100`, set in `modules/autostart.lua`; it was 516).
- **Screenshots** (`~/.local/bin/screenshot`): every mode saves to `~/Pictures/Screenshots` AND copies the PNG to the clipboard, with a notification. Selector colours follow the wallpaper palette.

| Key | Action | Status |
|---|---|---|
| SUPER+SHIFT+S | region -> file + clipboard | same key, now also copies |
| SUPER+SHIFT+C | region -> clipboard only (no file) | unchanged |
| PRINT | whole screen -> file + clipboard | new |
| SUPER+ALT+S | region -> swappy annotate (Save/Copy inside) | new |
| SUPER+V | clipboard picker, last 10 | same key, new picker |

Tested: region and full-screen capture put an `image/png` on the clipboard of the right size and appear in history. Not tested by hand: clicking an item in the picker (the index->entry lookup was verified without the UI).
Files: `modules/keybinds.lua`, `modules/autostart.lua`, `~/.local/bin/{screenshot,rofi-clip}`.

## Waybar watchdog + battery popup

- `~/.local/bin/waybar-watchdog` (autostarted, single instance via flock) restarts Waybar if it crashes; waits 2 s so the theme switcher's own restart is not raced.
- `~/.local/bin/battery-popup` (autostarted): GTK3 layer-shell card for charger plugged/unplugged, low (20/10/5%) and full events. Preview with `battery-popup test <charging|plugged|full|battery|low|critical> [pct]`.
- Wired in `modules/autostart.lua`. Palette regenerated from the current wallpaper (`modules/colors.lua`, `hyprlock-colors.conf`).

## Serpantinum trial (evaluated, not adopted)

Tried the Serpantinum Quickshell desktop shell in a sandbox (`~/trial`, isolated XDG dirs, telemetry/auto-update off). Looked good, but: ~578 MB RSS and ~9% CPU vs Waybar+swaync; its own wallpaper layer stacks on hyprpaper (the bug fixed earlier); it duplicates the launcher, media card, lock and theming already built. Decision: keep Waybar + swaync. `~/trial/stop-trial.sh` restores them; `SUPER+CTRL+SHIFT+R` runs it. The trial folder is kept for borrowing ideas (floating bar, dock).

## Waybar popouts (`~/.local/bin/bar-popup`)

Borrowed from the Serpantinum trial without its RAM cost. Clicking a Waybar module opens a floating glass card under the bar (GTK3 + layer-shell, spawn on click, exits on close, 0 idle cost):

| Module | Left click | Right click |
|---|---|---|
| network | Wi-Fi list (cached instantly, fresh scan after), toggle, click to connect/disconnect | nm-connection-editor |
| bluetooth | paired devices, toggle, click to connect/disconnect | blueman-manager |
| pulseaudio | volume slider, mute, output picker | pavucontrol |
| clock | time + month calendar with prev/next | |
| battery | %, W draw, time left, power profile | |
| mpris | existing media card | |

Same module again toggles it closed; a different one replaces it; click-away or Esc closes. Colours come from `wallpal-colors.css` (follow the wallpaper). Layer rule `bar-popup` in `modules/rules.lua` (blur + popin). Waybar `config` on-click entries changed.

## Media card v2 (SUPER+M): vinyl + lyrics

Rebuilt `~/.config/media-popup/media.py` after the Serpantinum media popout (backup: `media.py.before-lyrics`). 480x440 cairo card, same toggle protocol and key.
- **Top:** album art as a spinning vinyl (rotates only while playing) ringed by a radial equalizer; title, "By artist", chips (output device, "Via player"), plain progress bar with knob (click/drag to seek), prev / play-pause / next.
- **Tabs:** *Lyrics* (LRCLIB synced lyrics, current line highlighted in the art's accent colour, smooth scroll, edge fade, click a line to seek) and *Equalizer* (32 bars). *Select a local file* picks a `.lrc` through zenity and caches it for that track.
- **Data:** equalizer from `cava` (config `cava-card.conf`, stdout, started only while visible+playing, stopped on close); lyrics fetched in a thread and cached in `~/.cache/media-popup/lyrics/`. No lyrics service is contacted until the card opens; the track title/artist/album/duration are sent to lrclib.net.
- **Cost:** 0 when closed (process exits). Open and playing: ~15% of one core (+~3% cava), ~90 MB. Cut from 26% by prerendering the vinyl and redrawing only changed regions.
- Removed from the old card: shuffle and the local "like" heart (not in the new design).
- Window rule `media-popup` size is now `480 440`.

## Wi-Fi / Bluetooth orbit card (`~/.local/bin/net-popup`)

Replaces the plain list popups for the network and bluetooth modules, in the style of the Serpantinum network popout (restyled in cairo, no QML). One card, two tabs:
- **Wi-Fi:** glowing core with the connected network, chips joined by curved lines: Scan, signal %, security, and the 4 strongest other networks (click = connect; saved profiles first, otherwise a zenity password prompt).
- **Bluetooth:** ring with the Bluetooth glyph, paired devices (unnamed MAC-only entries hidden) as chips; click = connect/disconnect; Scan runs a 6 s discovery.
- Bottom: Wi-Fi | Bluetooth switch and a power button (turns the active radio on/off). Esc / click-away closes; same Waybar module toggles it.
- Waybar: `network` and `bluetooth` left click -> `net-popup`; right click still opens nm-connection-editor / blueman. Volume, clock and battery keep `bar-popup`.
- Idle cost ~0% CPU, ~67 MB (it redraws only on hover/click, or while scanning). Colours come from `~/.cache/wallpal/colors.json`. Layer namespace `bar-popup` (blur rule already covers it).
