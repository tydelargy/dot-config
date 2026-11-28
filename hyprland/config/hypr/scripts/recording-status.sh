#!/bin/bash
# Waybar module: shows a red REC indicator with elapsed time while wf-recorder
# runs; prints nothing (module hides) otherwise. Click it to stop.
pid="$(pgrep -xo wf-recorder)" || exit 0
t="$(ps -o etimes= -p "$pid" | tr -d ' ')"
printf '{"text":"\\uf111  REC %02d:%02d","class":"recording","tooltip":"Click to stop recording"}\n' $((t/60)) $((t%60))
