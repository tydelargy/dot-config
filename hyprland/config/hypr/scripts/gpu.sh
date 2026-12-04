#!/bin/bash
# Waybar GPU module: prints nothing (module hides) unless an NVIDIA GPU answers.
command -v nvidia-smi >/dev/null || exit 0
# Hybrid laptops: nvidia-smi wakes a runtime-suspended dGPU (battery drain).
# If every NVIDIA device is asleep, report that instead of querying it.
awake=0; found=0
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] || continue
    [[ "$(cat "$d/class" 2>/dev/null)" == 0x03* ]] || continue
    found=1
    [ "$(cat "$d/power/runtime_status" 2>/dev/null)" = suspended ] || awake=1
done
if [ "$found" = 1 ] && [ "$awake" = 0 ]; then
    printf '{"text":"GPU off","tooltip":"NVIDIA dGPU is asleep","class":"off"}\n'
    exit 0
fi
out="$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total \
       --format=csv,noheader,nounits 2>/dev/null | head -1)" || exit 0
[ -n "$out" ] || exit 0
IFS=', ' read -r util temp used total <<<"$out"
printf '{"text":"GPU %s%% %s°C","tooltip":"VRAM %s/%s MiB"}\n' "$util" "$temp" "$used" "$total"
