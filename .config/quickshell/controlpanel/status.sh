#!/bin/sh
# One key=value line per system state; polled only while the panel is open.
on() { if "$@" >/dev/null 2>&1; then echo 1; else echo 0; fi; }
echo "wifi=$(on sh -c '[ "$(nmcli radio wifi)" = enabled ]')"
echo "ssid=$(nmcli -t -f active,ssid dev wifi list --rescan no 2>/dev/null | sed -n 's/^yes://p' | head -1)"
echo "bt=$(on sh -c 'bluetoothctl show | grep -q "Powered: yes"')"
echo "btdev=$(bluetoothctl devices Connected 2>/dev/null | head -1 | cut -d' ' -f3-)"
echo "air=$(on sh -c '! rfkill -n -o SOFT | grep -qw unblocked')"
echo "dnd=$(on sh -c '[ "$(swaync-client -D)" = true ]')"
echo "awake=$(on sh -c '! pgrep -x hypridle')"
echo "rec=$(on pgrep -x wf-recorder)"
echo "snow=$(on pgrep -f '[q]s -c snow')"
echo "nightok=$(on command -v hyprsunset)"
echo "night=$(on pgrep -x hyprsunset)"
echo "bright=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %)"
b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
[ -n "$b" ] && echo "bat=$(cat $b/capacity)" && echo "batst=$(cat $b/status)"
