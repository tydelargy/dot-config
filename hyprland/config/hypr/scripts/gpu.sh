#!/bin/bash
# Waybar GPU module: prints nothing (module hides) unless an NVIDIA GPU answers.
command -v nvidia-smi >/dev/null || exit 0
out="$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total \
       --format=csv,noheader,nounits 2>/dev/null | head -1)" || exit 0
[ -n "$out" ] || exit 0
IFS=', ' read -r util temp used total <<<"$out"
printf '{"text":"GPU %s%% %s°C","tooltip":"VRAM %s/%s MiB"}\n' "$util" "$temp" "$used" "$total"
