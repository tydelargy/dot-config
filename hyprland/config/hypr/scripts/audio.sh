#!/bin/bash
# Audio routing menu (fuzzel). Needs pactl (pulseaudio-utils; works on PipeWire).
#   audio.sh           choose the default OUTPUT (moves playing apps along)
#   audio.sh app       move one playing app to a chosen output
#   audio.sh input     choose the default INPUT (microphone)
#   audio.sh mixer     open pavucontrol on the Output Devices tab
set -euo pipefail

if [[ "${1:-}" == mixer ]]; then exec pavucontrol -t 3; fi
command -v pactl >/dev/null || { notify-send "audio.sh" "pactl missing: install pulseaudio-utils"; exit 1; }

pick() {   # pick <prompt>  (reads lines on stdin, prints chosen index, 0-based)
    fuzzel --dmenu --index --prompt "$1  " --width 60 --lines 12
}

# Output list: one line per sink, "name<TAB>label". Marks the default with a dot.
sinks() {
    local def; def="$(pactl get-default-sink)"
    pactl -f json list sinks | jq -r --arg def "$def" '.[] |
        "\(.name)\t\(if .name==$def then "● " else "  " end)\(.description)  ·  \((.volume|to_entries[0].value.value_percent) // "?")\(if .mute then "  (muted)" else "" end)"'
}

choose_sink() {   # prints the chosen sink name
    local list names labels idx
    list="$(sinks)"
    mapfile -t names  < <(cut -f1 <<<"$list")
    mapfile -t labels < <(cut -f2 <<<"$list")
    idx="$(printf '%s\n' "${labels[@]}" | pick "$1")" || exit 0
    printf '%s' "${names[$idx]}"
}

case "${1:-output}" in
    output)
        sink="$(choose_sink output)"
        pactl set-default-sink "$sink"
        # Move everything already playing, so the change is audible right away.
        for id in $(pactl -f json list sink-inputs | jq -r '.[].index'); do
            pactl move-sink-input "$id" "$sink" || true
        done
        notify-send -t 2500 "Output" "$(pactl -f json list sinks | jq -r --arg n "$sink" '.[]|select(.name==$n)|.description')"
        ;;
    app)
        mapfile -t ids    < <(pactl -f json list sink-inputs | jq -r '.[].index')
        mapfile -t labels < <(pactl -f json list sink-inputs | jq -r '.[] |
            "\(.properties["application.name"] // "app")  —  \(.properties["media.name"] // "")"')
        [[ ${#ids[@]} -gt 0 ]] || { notify-send "Audio" "Nothing is playing"; exit 0; }
        i="$(printf '%s\n' "${labels[@]}" | pick app)" || exit 0
        sink="$(choose_sink "send to")"
        pactl move-sink-input "${ids[$i]}" "$sink"
        notify-send -t 2500 "Moved" "${labels[$i]%%  —*}"
        ;;
    input)
        mapfile -t names  < <(pactl -f json list sources | jq -r '.[]|select(.name|endswith(".monitor")|not)|.name')
        mapfile -t labels < <(pactl -f json list sources | jq -r --arg d "$(pactl get-default-source)" '.[]|select(.name|endswith(".monitor")|not)|
            "\(if .name==$d then "● " else "  " end)\(.description)"')
        i="$(printf '%s\n' "${labels[@]}" | pick input)" || exit 0
        pactl set-default-source "${names[$i]}"
        notify-send -t 2500 "Input" "${labels[$i]#??}"
        ;;
    *) echo "usage: audio.sh [output|app|input|mixer]" >&2; exit 2 ;;
esac
