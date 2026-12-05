#!/bin/sh
f="${XDG_RUNTIME_DIR:-/tmp}/caffeine"
if [ "$1" = toggle ]; then
    if [ -e "$f" ]; then rm "$f"; else : > "$f"; fi
    pkill -SIGRTMIN+8 waybar
    exit
fi
[ -e "$f" ] && echo "[CAF:ON]" || echo "[CAF:OFF]"
