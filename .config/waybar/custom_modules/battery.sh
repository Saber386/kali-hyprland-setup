#!/usr/bin/env bash

capacity=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 0)
status=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo Unknown)

if [[ "$status" == "Charging" ]]; then
    printf '{"text":"⚡ %s%%","class":"charging","tooltip":"Battery: %s%% — Charging"}\n' "$capacity" "$capacity"
elif [[ "$status" == "Full" ]]; then
    printf '{"text":"▰ %s%%","class":"full","tooltip":"Battery: %s%% — Full"}\n' "$capacity" "$capacity"
else
    printf '{"text":"▰ %s%%","class":"battery","tooltip":"Battery: %s%% — %s"}\n' "$capacity" "$capacity" "$status"
fi
