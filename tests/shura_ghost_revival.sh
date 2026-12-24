#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m56-ghost-XXXXXXXX")
mode=guard
if [ -n "${KX_EARNED_SHURA_PROFILE:-}" ]; then mode=host; mkdir -p "$h/data/KXOfflineRPG"; cp "$KX_EARNED_SHURA_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"; fi
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Running $mode in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/shura_ghost_revival_${mode}.gd -- "$@"
