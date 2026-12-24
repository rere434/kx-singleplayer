#!/bin/sh
set -eu
: "${KX_REAL_ARRAY_PROFILE:?earlier genuine M72 earned formation profile}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m75-arrays-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_ARRAY_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual four original immortal arrays in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/immortal_arrays_actual_host.gd -- "$@"
