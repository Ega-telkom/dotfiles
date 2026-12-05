#!/bin/sh

pick() {
    data=$1; shift
    n=$(printf '%s\n' "$data" | wc -l)
    [ "$n" -gt 8 ] && n=8
    printf '%s\n' "$data" | fuzzel --dmenu --lines "$n" "$@"
}

ask() {
    echo | fuzzel --dmenu --lines 0 --prompt "$1"
}

info() {
    niri msg --json outputs | jq -c --arg n "$1" '.[$n]'
}

out_rows() {
    niri msg --json outputs | jq -r '
        to_entries[] | .value
        | .current_mode as $i
        | [ .name,
            (if $i == null then "off" else (.modes[$i] | "\(.width)x\(.height)@\((.refresh_rate / 1000) | floor)") end),
            (if .logical == null then "-" else "\(.logical.scale)x" end) ]
        | @tsv'
}

active_count() {
    niri msg --json outputs | jq '[.[] | select(.logical != null)] | length'
}

keep() {
    printf 'Keep\nRevert\n' \
      | timeout 10 fuzzel --dmenu --lines 2 --prompt "keep changes? " --placeholder "if not, it will be reverted in 10s" \
      | grep -qx Keep
}

transform_cli() {
    printf '%s' "$1" | tr 'A-Z' 'a-z' | sed 's/^_//; s/^flipped\([0-9]\)/flipped-\1/'
}

pos_set() {
    err=$(niri msg output "$1" position set -- "$2" "$3" 2>&1) || pick "$err" >/dev/null
}

stop_mirror() {
    pkill -x wl-mirror
}

# Right now niri doesn't support native mirroring yet
# See: https://github.com/niri-wm/niri/discussions/1152
# If niri happens to support it in the future this function may become obselete
# But in the bright side we don't have to rely on wl-mirror
mirror_menu() {
    names=$(niri msg --json outputs | jq -r 'to_entries[] | select(.value.logical != null) | .key')
    src=$(pick "$names" --prompt "mirror from> ") || return
    printf '%s\n' "$names" | grep -qxF -- "$src" || return
    targets=$(printf '%s\n' "$names" | grep -vxF -- "$src")
    dst=$(pick "$targets" --prompt "to> ") || return
    printf '%s\n' "$targets" | grep -qxF -- "$dst" || return

    stop_mirror
    setsid wl-mirror "$src" >/dev/null 2>&1 &

    id=""
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        id=$(niri msg --json windows | jq -r '[.[] | select((.app_id // "") | test("wl.?mirror"; "i"))] | last | .id // empty')
        [ -n "$id" ] && break
        sleep 0.3
    done
    [ -z "$id" ] && return

    niri msg action focus-window --id "$id"
    niri msg action move-window-to-monitor "$dst"
    niri msg action fullscreen-window
}

mode_menu() {
    name=$1
    modes=$(info "$name" | jq -r '
        .current_mode as $c | .modes | to_entries[]
        | [(.key == $c), .value.width, .value.height, .value.refresh_rate] | @tsv' \
      | awk -F'\t' '{printf "%s\t%dx%d@%d.%03d\n", ($1=="true"?"*":" "), $2, $3, int($4/1000), $4%1000}')
    [ -z "$modes" ] && return
    rows=$(printf '%s\n' "$modes" | awk -F'\t' '{print $1" "$2}')
    sel=$(pick "$rows" --prompt "mode > ") || return
    n=$(printf '%s\n' "$rows" | grep -nxF -- "$sel" | head -1 | cut -d: -f1)
    [ -z "$n" ] && return
    new=$(printf '%s\n' "$modes" | sed -n "${n}p" | cut -f2)
    old=$(printf '%s\n' "$modes" | awk -F'\t' '$1=="*"{print $2}')
    niri msg output "$name" mode "$new"
    keep || { [ -n "$old" ] && niri msg output "$name" mode "$old"; }
}

scale_menu() {
    name=$1
    old=$(info "$name" | jq -r '.logical.scale')
    v=$(pick "auto
1
1.25
1.5
1.75
2" --prompt "scale($old) > " --placeholder "1.25 / =1.667") || return
    case $v in =*) v=${v#=} ;; esac
    case $v in
        auto) ;;
        ''|*[!0-9.]*) return ;;
    esac
    niri msg output "$name" scale "$v"
    keep || niri msg output "$name" scale "$old"
}

rotate_menu() {
    name=$1
    old=$(transform_cli "$(info "$name" | jq -r '.logical.transform')")
    t=$(pick "normal
90
180
270
flipped
flipped-90
flipped-180
flipped-270" --prompt "rotate($old) > ") || return
    case $t in
        normal|90|180|270|flipped|flipped-90|flipped-180|flipped-270) ;;
        *) return ;;
    esac
    niri msg output "$name" transform "$t"
    keep || niri msg output "$name" transform "$old"
}

position_menu() {
    name=$1
    me=$(info "$name")
    w=$(printf '%s' "$me" | jq -r '.logical.width')
    h=$(printf '%s' "$me" | jq -r '.logical.height')
    others=$(niri msg --json outputs | jq -r --arg n "$name" '
        to_entries[] | select(.key != $n and .value.logical != null)
        | [.key, .value.logical.x, .value.logical.y, .value.logical.width, .value.logical.height] | @tsv')

    choices="Auto
Manual..."
    for o in $(printf '%s\n' "$others" | cut -f1); do
        choices="$choices
Right of $o
Left of $o
Above $o
Below $o"
    done

    sel=$(pick "$choices" --prompt "position > ") || return
    case $sel in
        Auto)
            niri msg output "$name" position auto
            return
            ;;
        Manual*)
            xy=$(ask "x y: ") || return
            set -- $xy
            case "$1$2" in ''|*[!0-9-]*) return ;; esac
            pos_set "$name" "$1" "$2"
            return
            ;;
        "Right of "*|"Left of "*|"Above "*|"Below "*) ;;
        *) return ;;
    esac

    o=${sel##* }
    line=$(printf '%s\n' "$others" | awk -F'\t' -v o="$o" '$1==o')
    ox=$(printf '%s' "$line" | cut -f2)
    oy=$(printf '%s' "$line" | cut -f3)
    ow=$(printf '%s' "$line" | cut -f4)
    oh=$(printf '%s' "$line" | cut -f5)
    case $sel in
        Right*) x=$((ox + ow));              y=$((oy + (oh - h) / 2)) ;;
        Left*)  x=$((ox - w));               y=$((oy + (oh - h) / 2)) ;;
        Above*) x=$((ox + (ow - w) / 2));    y=$((oy - h)) ;;
        Below*) x=$((ox + (ow - w) / 2));    y=$((oy + oh)) ;;
    esac
    pos_set "$name" "$x" "$y"
}

output_menu() {
    name=$1
    while :; do
        data=$(info "$name")
        [ -z "$data" ] || [ "$data" = null ] && return
        state=$(printf '%s' "$data" | jq -r 'if .logical == null then "off" else "on" end')

        if [ "$state" = off ]; then
            items="Turn on"
        else
            items="Mode...
Scale...
Rotate...
Position..."
            if [ "$(printf '%s' "$data" | jq -r '.vrr_supported')" = true ]; then
                vrr=$(printf '%s' "$data" | jq -r '.vrr_enabled')
                items="$items
VRR: $vrr"
            fi
            if [ "$(active_count)" -gt 1 ]; then
                items="$items
Turn off"
            fi
        fi

        act=$(pick "$items" --prompt "$name > ") || return
        case $act in
            Mode*)     mode_menu "$name" ;;
            Scale*)    scale_menu "$name" ;;
            Rotate*)   rotate_menu "$name" ;;
            Position*) position_menu "$name" ;;
            VRR*)
                if [ "$vrr" = true ]; then
                    niri msg output "$name" vrr off
                else
                    niri msg output "$name" vrr on
                fi
                ;;
            "Turn on")
                niri msg output "$name" on
                ;;
            "Turn off")
                niri msg output "$name" off
                keep || niri msg output "$name" on
                ;;
        esac
    done
}

list=$(out_rows)
[ -z "$list" ] && exit

if [ "$(printf '%s\n' "$list" | wc -l)" -eq 1 ]; then
    output_menu "$(printf '%s' "$list" | cut -f1)"
    exit
fi

extra=""
if [ "$(active_count)" -gt 1 ]; then
    if pgrep -x wl-mirror >/dev/null; then
        extra="Stop mirror"
    else
        extra="Mirror..."
    fi
fi

rows=$(printf '%s\n' "$list" | awk -F'\t' '{printf "%-10s %-16s %s\n", $1, $2, $3}')
off=0
if [ -n "$extra" ]; then
    rows="$extra
$rows"
    off=1
fi

sel=$(pick "$rows" --prompt "display> ") || exit
n=$(printf '%s\n' "$rows" | grep -nxF -- "$sel" | head -1 | cut -d: -f1)
[ -z "$n" ] && exit

if [ "$off" -eq 1 ] && [ "$n" -eq 1 ]; then
    case $sel in
        Mirror*) mirror_menu ;;
        Stop*)   stop_mirror ;;
    esac
    exit
fi

output_menu "$(printf '%s\n' "$list" | sed -n "$((n - off))p" | cut -f1)"
