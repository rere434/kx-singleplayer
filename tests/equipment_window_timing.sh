#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?local Godot 4.6}" "${KX_SOURCE:?5670 resource root}" "${KX_M62_USERDIR:?completed isolated M62 test slot, containing the physical 52 ring 140034}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-equip-bench-XXXXXXXX");mkdir -p "$h/data/KXOfflineRPG" "$h/cfg" "$h/cache"
cp -- "$KX_M62_USERDIR/connection.json" "$KX_M62_USERDIR/slot-01.json" "$h/data/KXOfflineRPG/"
echo "isolated timing home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/..";pwd)" -s tests/equipment_window_timing.gd -- --asset-root="$KX_SOURCE"
