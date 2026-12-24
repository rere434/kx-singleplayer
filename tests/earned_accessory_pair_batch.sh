#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6}" "${KX_SOURCE:?locally extracted 5670 sources}" "${KX_M60_USERDIR:?isolated completed 15-win QA slot directory}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pair-batch-host-XXXXXXXX")
d="$h/data/KXOfflineRPG";mkdir -p "$d" "$h/config" "$h/cache"
cp -- "$KX_M60_USERDIR/connection.json" "$KX_M60_USERDIR/slot-01.json" "$d/"
echo "Isolated test home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/.." && pwd)" -s tests/earned_accessory_pair_batch.gd -- --asset-root="$KX_SOURCE"
