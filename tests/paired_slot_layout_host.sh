#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 executable}" "${KX_SOURCE:?local 5670 client resource root}" "${KX_M64_USERDIR:?isolated 21-win test save, not the player profile}"
root=$(cd "$(dirname "$0")/..";pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-paired-layout-host-XXXXXXXX")
mkdir -p "$h/cfg" "$h/cache" "$h/data/KXOfflineRPG";cp -- "$KX_M64_USERDIR/connection.json" "$KX_M64_USERDIR/slot-01.json" "$h/data/KXOfflineRPG/"
echo "paired equipment test home=$h"
HOME="$h" XDG_CONFIG_HOME="$h/cfg" XDG_DATA_HOME="$h/data" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$root" -s tests/paired_slot_layout_host.gd -- --asset-root="$KX_SOURCE"
