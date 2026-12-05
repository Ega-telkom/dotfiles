#!/bin/sh
l="${XDG_RUNTIME_DIR:-/tmp}/locked"
[ -e "$l" ] && exit
: > "$l"
swaylock
rm -f "$l"
