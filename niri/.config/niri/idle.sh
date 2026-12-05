#!/bin/bash
power_profile() {
    for t in /sys/class/power_supply/*/type; do
        [ "$(cat "$t")" = Mains ] && [ "$(cat "${t%type}online")" = 1 ] && { echo ac; return; }
    done
    ls /sys/class/power_supply/BAT* >/dev/null 2>&1 && echo bat || echo ac
}

caf="${XDG_RUNTIME_DIR:-/tmp}/caffeine"
locked="${XDG_RUNTIME_DIR:-/tmp}/locked"
lockfg="$HOME/.config/niri/lock.sh"

start() {
    if [ "$1" = bat ]; then lock=180 off=240 sus=600; else lock=300 off=360 sus=900; fi
    swayidle -w \
        timeout "$lock" "[ -e '$caf' ] || '$lockfg' &" \
        timeout "$off" "[ -e '$caf' ] && ! [ -e '$locked' ] || niri msg action power-off-monitors" \
        timeout "$sus" "[ -e '$caf' ] || loginctl suspend" \
        before-sleep 'swaylock -f' &
    pid=$!
}

trap 'kill "$pid" 2>/dev/null; pkill -P $$ udevadm; exit' INT TERM

cur=$(power_profile)
start "$cur"

while read -r _; do
    new=$(power_profile)
    [ "$new" = "$cur" ] && continue
    kill "$pid"; wait "$pid" 2>/dev/null
    cur=$new
    start "$cur"
done < <(udevadm monitor --udev --subsystem-match=power_supply)
