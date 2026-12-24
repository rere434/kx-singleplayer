#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 executable}" "${KX_SOURCE:?local 5670 client resource root}" "${KX_SEVENTH_WIN_LUOSHA_TEST_SLOT:?verified actual seven-win sixth-school test slot}"
root=$(cd "$(dirname "$0")/..";pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-sixth-refine-XXXXXXXX")
mkdir -p "$h/cfg" "$h/cache" "$h/data/KXOfflineRPG"; cp -- "$KX_SEVENTH_WIN_LUOSHA_TEST_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
echo "sixth-school equipment test home=$h"
HOME="$h" XDG_CONFIG_HOME="$h/cfg" XDG_DATA_HOME="$h/data" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$root" -s tests/sixth_school_refine_host.gd -- --asset-root="$KX_SOURCE"
