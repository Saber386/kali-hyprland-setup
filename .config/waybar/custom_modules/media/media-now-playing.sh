#!/usr/bin/env bash

last=""

while true; do
    status="$(playerctl status 2>/dev/null || true)"

    if [[ "$status" == "Playing" ]]; then
        title="$(playerctl metadata --format '{{title}} - {{artist}}' 2>/dev/null || true)"
    else
        title=""
    fi

    # Emit only when the displayed text changes.
    if [[ "$title" != "$last" ]]; then
        printf '%s\n' "$title"
        last="$title"
    fi

    sleep 1
done
