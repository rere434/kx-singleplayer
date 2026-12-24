#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m55-caps-XXXXXXXX"); mkdir -p "$h/data/KXOfflineRPG"
mode=guard
if [ -n "${KX_EARNED_PENGLAI_PROFILE:-}" ]; then mode=host; cp "$KX_EARNED_PENGLAI_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"; fi
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing $mode in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/penglai_positive_caps_${mode}.gd -- "$@"
