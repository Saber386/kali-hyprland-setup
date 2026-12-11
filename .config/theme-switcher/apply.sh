#!/usr/bin/env bash
set -euo pipefail

BASE="$HOME/.config"
WAYBAR="$BASE/waybar"
PALETTE="$BASE/theme-switcher/palettes/tokyo-night.conf"
KITTY="$BASE/kitty/kitty.conf"
HYPR="$BASE/hypr/hyprland.conf"

# Tokyo Night is the only supported theme.
source "$PALETTE"

# Update Kitty while preserving its other settings.
if [[ -f "$KITTY" ]]; then
    tmp=$(mktemp)
    awk -v bg="$BG" -v fg="$FG" -v accent="$ACCENT" \
        -v muted="$MUTED" -v red="$RED" -v green="$GREEN" \
        -v yellow="$YELLOW" -v blue="$BLUE" -v cyan="$CYAN" '
        /^foreground[[:space:]]/ { print "foreground " fg; next }
        /^background[[:space:]]/ { print "background " bg; next }
        /^selection_foreground[[:space:]]/ { print "selection_foreground " bg; next }
        /^selection_background[[:space:]]/ { print "selection_background " accent; next }
        /^url_color[[:space:]]/ { print "url_color " accent; next }
        /^color0[[:space:]]/ { print "color0 " bg; next }
        /^color1[[:space:]]/ { print "color1 " red; next }
        /^color2[[:space:]]/ { print "color2 " green; next }
        /^color3[[:space:]]/ { print "color3 " yellow; next }
        /^color4[[:space:]]/ { print "color4 " blue; next }
        /^color5[[:space:]]/ { print "color5 " accent; next }
        /^color6[[:space:]]/ { print "color6 " cyan; next }
        /^color7[[:space:]]/ { print "color7 " fg; next }
        /^color8[[:space:]]/ { print "color8 " muted; next }
        /^color9[[:space:]]/ { print "color9 " red; next }
        /^color10[[:space:]]/ { print "color10 " green; next }
        /^color11[[:space:]]/ { print "color11 " yellow; next }
        /^color12[[:space:]]/ { print "color12 " blue; next }
        /^color13[[:space:]]/ { print "color13 " accent; next }
        /^color14[[:space:]]/ { print "color14 " cyan; next }
        /^color15[[:space:]]/ { print "color15 " fg; next }
        { print }
    ' "$KITTY" > "$tmp"
    cat "$tmp" > "$KITTY"
    rm -f "$tmp"
    kitty @ set-colors --all --configured "$KITTY" 2>/dev/null || true
fi

# Update Hyprland border colours.
cat > "$BASE/hypr/theme-colors.conf" <<EOF2
general {
    col.active_border = rgba(${ACCENT#\#}ff)
    col.inactive_border = rgba(${MUTED#\#}ff)
}
EOF2

if ! grep -Fq 'source = ~/.config/hypr/theme-colors.conf' "$HYPR"; then
    printf '\nsource = ~/.config/hypr/theme-colors.conf\n' >> "$HYPR"
fi

printf 'tokyo-night\n' > "$BASE/theme-switcher/current"

# Restart Waybar without replacing its layout or stylesheet.
pkill -x waybar 2>/dev/null || true
sleep 0.5
waybar -c "$WAYBAR/config" -s "$WAYBAR/style.css" \
    >/tmp/waybar.log 2>&1 &

hyprctl reload

echo "Tokyo Night applied. Waybar glass stylesheet preserved."
