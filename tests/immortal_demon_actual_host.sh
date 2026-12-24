#!/bin/sh
set -eu
: "${KX_REAL_DEMON_PROFILE:?previous genuine new level-cap profile}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m74-demon-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_DEMON_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual original Tianmo in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/immortal_demon_actual_host.gd -- "$@"
