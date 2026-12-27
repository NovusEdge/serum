#!/bin/sh
# Two-pass loudnorm to -14 LUFS integrated, -1 dBTP, 11 LU range. Usage: score/master.sh in.wav out.wav
set -eu
target="I=-14:TP=-1:LRA=11"
measured=$(ffmpeg -hide_banner -nostats -i "$1" -af "loudnorm=$target:print_format=json" -f null - 2>&1 | sed -n '/^{/,/^}/p')
get() { printf '%s' "$measured" | jq -r ".$1"; }
ffmpeg -v error -y -i "$1" -af "loudnorm=$target:measured_I=$(get input_i):measured_TP=$(get input_tp):measured_LRA=$(get input_lra):measured_thresh=$(get input_thresh):offset=$(get target_offset):linear=true" -ar 48000 "$2"
ffmpeg -hide_banner -nostats -i "$2" -af ebur128=peak=true -f null - 2>&1 | grep -E '^\s+(I|Peak):' | tr -s ' '
