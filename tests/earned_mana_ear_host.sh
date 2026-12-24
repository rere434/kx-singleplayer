#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6}" "${KX_SOURCE:?locally extracted 5670 sources}" "${KX_M43_USERDIR:?isolated completed 13-win QA slot directory}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-ear-exchange-host-XXXXXXXX")
d="$h/data/KXOfflineRPG";mkdir -p "$d" "$h/config" "$h/cache"
cp -- "$KX_M43_USERDIR/connection.json" "$KX_M43_USERDIR/slot-01.json" "$d/"
echo "Isolated test home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/.." && pwd)" -s tests/earned_mana_ear_host.gd -- --asset-root="$KX_SOURCE"
