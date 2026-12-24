#!/bin/sh
set -eu
: "${KX_REAL_PRACTICE_PROFILE:?genuine earlier Earth19 archived file}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m81-practice-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_PRACTICE_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual independent active practice in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/active_practice_actual_host.gd -- "$@"
