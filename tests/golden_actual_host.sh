#!/bin/sh
set -eu
: "${KX_REAL_GOLDEN_PROFILE:?previous genuinely earned full Heaven29 or Golden actual archive}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m80-golden-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_GOLDEN_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "True Golden succession in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/golden_actual_host.gd -- "$@"
