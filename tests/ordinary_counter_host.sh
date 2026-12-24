#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 executable}" "${KX_SOURCE:?your private local 5670 source}" "${KX_REPAIR_TEST_USERDIR:?isolated genuine 35-win profile, not a player save}"
root=$(cd "$(dirname "$0")/..";pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-ordinary-counter-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG" "$h/preferences" "$h/cache"
cp -- "$KX_REPAIR_TEST_USERDIR/slot-01.json" "$KX_REPAIR_TEST_USERDIR/connection.json" "$h/data/KXOfflineRPG/"
echo "ordinary counter test home=$h"
HOME="$h" XDG_CONFIG_HOME="$h/preferences" XDG_DATA_HOME="$h/data" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$root" -s tests/ordinary_counter_host.gd -- --asset-root="$KX_SOURCE"
