#!/bin/sh
kind=$1
case $kind in
    sink)   stream=sink-input ;;
    source) stream=source-output ;;
    *)      exit 1 ;;
esac

pick() {
    data=$1; shift
    n=$(printf '%s\n' "$data" | wc -l)
    [ "$n" -gt 8 ] && n=8
    printf '%s\n' "$data" | fuzzel --dmenu --lines "$n" "$@"
}

apply() {
    id=$1 val=$2
    case $val in
        m|M)
            pactl "set-$stream-mute" "$id" toggle
            ;;
        +*|-*)
            n=${val#?}
            n=${n%\%}
            case $n in ''|*[!0-9]*) return ;; esac
            pactl "set-$stream-volume" "$id" "${val%\%}%"
            ;;
        ''|*[!0-9%]*)
            return
            ;;
        *)
            val=${val%\%}
            [ "$val" -gt 150 ] && val=150
            pactl "set-$stream-volume" "$id" "${val}%"
            ;;
    esac
}

app_list() {
    pactl --format=json list "${stream}s" | jq -r '
        def appname:
            .properties as $p
            | ([
                $p["application.name"],
                $p["application.id"],
                $p["application.process.binary"],
                $p["device.description"],
                $p["node.description"],
                $p["node.nick"],
                $p["node.name"],
                $p["client.name"],
                $p["media.name"]
            ] | map(select(. != null and . != "")) | .[0] // "unknown");

        .[] | [
            .index,
            appname,
            (if .mute then "MUTE" else
                (.volume | to_entries[0].value.value_percent)
            end)
        ] | @tsv
    '
}

app_vol() {
    app_list | awk -F'\t' -v i="$1" '$1==i{print $3}'
}

shorthand() {
    input=$1
    target=$(printf '%s' "${input%%>*}" | sed 's/^ *//;s/ *$//' | tr 'A-Z' 'a-z')
    val=$(printf '%s' "${input#*>}" | tr -d ' ')
    [ -z "$target" ] && return
    app_list \
      | awk -F'\t' -v t="$target" 'index(tolower($2),t){print $1}' \
      | while read -r id; do apply "$id" "$val"; done
}

apps_menu() {
    list=$(app_list)
    [ -z "$list" ] && exit
    rows=$(printf '%s\n' "$list" | awk -F'\t' '{printf "%-5s %s\n", $3, $2}')
    sel=$(pick "$rows") || exit

    case $sel in
        *">"*) shorthand "$sel"; exit ;;
    esac

    n=$(printf '%s\n' "$rows" | grep -nxF -- "$sel" | head -1 | cut -d: -f1)
    [ -z "$n" ] && exit
    line=$(printf '%s\n' "$list" | sed -n "${n}p")
    id=$(printf '%s' "$line" | cut -f1)
    name=$(printf '%s' "$line" | cut -f2)

    while :; do
        volume=$(app_vol "$id")
        [ -z "$volume" ] && exit
        act=$(pick "Mute/Unmute" --prompt "$name($volume) > " --placeholder "40 / +4 / -4 / m") || exit
        case $act in
            Mute/Unmute)
                apply "$id" m
                ;;
            =*)
                apply "$id" "${act#=}"
                ;;
            *)
                apply "$id" "$act"
                ;;
        esac
    done
}

default=$(pactl get-default-"$kind")
list=$(pactl list "${kind}s" \
  | awk '/^[ \t]+Name: /{sub(/^[ \t]+Name: /,""); n=$0}
         /^[ \t]+Description: /{sub(/^[ \t]+Description: /,""); print n"\t"$0}' \
  | grep -v '\.monitor')
devs=$(printf '%s\n' "$list" \
  | awk -F'\t' -v d="$default" '{printf "%s %s\n", ($1==d?"*":" "), $2}')
rows="  Applications...
$devs"

sel=$(pick "$rows") || exit

case $sel in
    *">"*) shorthand "$sel"; exit ;;
esac

n=$(printf '%s\n' "$rows" | grep -nxF -- "$sel" | head -1 | cut -d: -f1)
[ -z "$n" ] && exit

if [ "$n" -eq 1 ]; then
    apps_menu
    exit
fi

name=$(printf '%s\n' "$list" | sed -n "$((n-1))p" | cut -f1)
pactl set-default-"$kind" "$name"
