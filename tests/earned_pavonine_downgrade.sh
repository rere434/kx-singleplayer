#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6}" "${KX_SOURCE:?locally extracted 5670 sources}" "${KX_M61_USERDIR:?isolated completed 16-win QA slot directory}"
case "$(basename "$(dirname "$(dirname "$KX_M61_USERDIR")")")" in kx-pair-batch-host-*) ;; *) echo "Require previous isolated M61 QA demo, not a player save." >&2;exit 2;; esac
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pavonine-host-XXXXXXXX")
d="$h/data/KXOfflineRPG";mkdir -p "$d" "$h/config" "$h/cache"
cp -- "$KX_M61_USERDIR/connection.json" "$KX_M61_USERDIR/slot-01.json" "$d/"
echo "Isolated test home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/.." && pwd)" -s tests/earned_pavonine_downgrade.gd -- --asset-root="$KX_SOURCE"
