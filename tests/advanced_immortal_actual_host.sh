#!/bin/sh
set -eu
: "${KX_EARNED_ASCENT_PROFILE:?genuine prior earned initial ascent test slot}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m68-advanced-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
cp "$KX_EARNED_ASCENT_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing actual advanced progression in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/advanced_immortal_actual_host.gd -- "$@"
