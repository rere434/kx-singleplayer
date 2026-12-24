#!/bin/sh
set -eu
: "${KX_EARNED_ASCENT_PROFILE:?actual earlier genuine rank16 earned save}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m70-penglai-host-XXXXXXXX"); mkdir -p "$h/data/KXOfflineRPG"
cp "$KX_EARNED_ASCENT_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing actual compound skills in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/penglai_immortal_compound_actual_host.gd -- "$@"
