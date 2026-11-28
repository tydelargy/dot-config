#!/bin/bash
# Toggle a screen recording: pick a region with slurp, save to ~/Videos/Recordings.
# Never records the whole desktop (a phantom output can hang a full capture).
set -euo pipefail
if pkill -INT -x wf-recorder; then
    notify-send "Recording saved" "~/Videos/Recordings"
    exit 0
fi
dir="$HOME/Videos/Recordings"; mkdir -p "$dir"
geom="$(slurp)" || exit 0
notify-send "Recording started" "Red REC indicator in the bar; click it or press Super+Alt+R to stop"
exec wf-recorder -g "$geom" -f "$dir/$(date +%F_%H-%M-%S).mp4"
