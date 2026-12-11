#!/usr/bin/env bash
# wallpaper.sh <image|video>  - the ONLY wallpaper entry point.
# One renderer at a time -> palette (wallpal) -> reload consumers. No daemons.
set -uo pipefail
IN="${1:?usage: wallpaper.sh <image|video>}"; IN="$(realpath "$IN")"
CACHE="$HOME/.cache/wallpaper"; STATE="$HOME/.config/wallpal"; mkdir -p "$CACHE" "$STATE"

# Serialise rapid switches (queued, never parallel)
exec 9>"$CACHE/lock"; flock -w 30 9 || { echo "wallpaper.sh: busy" >&2; exit 1; }

stop() {  # stop <proc>: kill and wait until it is really gone
  pkill -x "$1" 2>/dev/null || return 0
  for _ in $(seq 1 50); do pgrep -x "$1" >/dev/null || return 0; sleep 0.1; done
  pkill -9 -x "$1" 2>/dev/null; sleep 0.2
}

MON=$(hyprctl monitors -j | python3 -c "import json,sys;m=json.load(sys.stdin)[0];print(m['name'],m['width'],m['height'])")
read -r NAME W H <<<"$MON"

case "${IN,,}" in *.mp4|*.mkv|*.webm|*.mov|*.avi|*.gif|*.m4v) MODE=video ;; *) MODE=still ;; esac
stop swaybg   # legacy renderer the gallery used to start

if [ "$MODE" = still ]; then
  stop mpvpaper
  # Cover-crop to the panel's native size: no letterbox, small texture in RAM.
  N=$([ -e "$CACHE/current-a.jpg" ] && [ ! -e "$CACHE/current-b.jpg" ] && echo b || echo a)
  OUT="$CACHE/current-$N.jpg"
  python3 -I - "$IN" "$OUT" "$W" "$H" <<'PY'
import sys
from PIL import Image, ImageOps
src, out, w, h = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
ImageOps.fit(Image.open(src).convert("RGB"), (w, h), Image.LANCZOS, centering=(0.5, 0.5)).save(out, quality=95)
PY
  [ -s "$OUT" ] || { echo "crop failed" >&2; exit 1; }
  # Transition: cover the wallpaper layer with the previous frame, swap underneath, then animate it away.
  PREV=$(ls "$CACHE"/current-[ab].jpg 2>/dev/null | grep -v -x "$OUT" | head -1)
  FX_PID=""
  FX_STYLE=$(cat "$STATE/transition" 2>/dev/null || echo random)
  if [ -n "$PREV" ] && [ "$FX_STYLE" != off ] && pgrep -x hyprpaper >/dev/null && [ -x "$HOME/.local/bin/wallpaper-fx" ]; then
    FX_FIFO=$(mktemp -u "$CACHE/fx.XXXXXX"); mkfifo "$FX_FIFO"
    setsid "$HOME/.local/bin/wallpaper-fx" "$PREV" "$FX_STYLE" >"$FX_FIFO" 2>/dev/null 9>&- &
    FX_PID=$!
    timeout 2 head -n1 "$FX_FIFO" >/dev/null   # wait until the overlay is on screen
    rm -f "$FX_FIFO"
  fi
  printf 'wallpaper {\n  monitor =\n  path = %s\n  fit_mode = cover\n}\nsplash = false\n' "$OUT" > "$STATE/hyprpaper.conf"
  if pgrep -x hyprpaper >/dev/null; then
    hyprctl hyprpaper wallpaper "$NAME,$OUT,cover" >/dev/null
  else
    setsid hyprpaper -c "$STATE/hyprpaper.conf" >/dev/null 2>&1 9>&- &
    sleep 0.6
  fi
  [ -n "$FX_PID" ] && kill -USR1 "$FX_PID" 2>/dev/null
  # the old frame is still needed by the overlay until it finishes; clean up afterwards
  ( [ -n "$FX_PID" ] && while kill -0 "$FX_PID" 2>/dev/null; do sleep 0.2; done; rm -f "$CACHE/current-$([ $N = a ] && echo b || echo a).jpg" ) >/dev/null 2>&1 9>&- &
  SRC="$OUT"; echo "$IN" > "$STATE/last-still"
else
  # Video: hyprpaper has no unload verb in 0.8.5; stopping it frees its texture.
  stop hyprpaper; stop mpvpaper
  setsid mpvpaper -p -o "no-audio loop hwdec=auto panscan=1.0 framedrop=vo cache=no" "$NAME" "$IN" >/dev/null 2>&1 9>&- &
  FRAME="${WALLPAPER_STILL:-}"
  if [ -z "$FRAME" ] || [ ! -s "$FRAME" ]; then
    FRAME="$CACHE/video-frame.png"
    ffmpeg -loglevel error -y -ss 3 -i "$IN" -frames:v 1 "$FRAME" 2>/dev/null || ffmpeg -loglevel error -y -i "$IN" -frames:v 1 "$FRAME" 2>/dev/null
  fi
  SRC="$FRAME"; echo "$IN" > "$STATE/last-video"
fi
echo "$MODE" > "$STATE/mode"

# Theme: wallpaper -> palette -> render color files (each app imports its own)
[ -s "${SRC:-}" ] && "$HOME/.local/bin/wallpal" "$SRC" >/dev/null

# Reload consumers (no restarts, no daemons)
hyprctl reload >/dev/null
pkill -SIGUSR2 -x waybar 2>/dev/null
for p in $(pidof kitty); do kill -SIGUSR1 "$p" 2>/dev/null; done
swaync-client -rs >/dev/null 2>&1
exit 0
