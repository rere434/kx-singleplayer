#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6}" "${KX_SOURCE:?5670 source root}" "${KX_M62_USERDIR:?previous isolated M62 QA slot}"
case "$(basename "$(dirname "$(dirname "$KX_M62_USERDIR")")")" in kx-pavonine-host-*) ;; *) exit 2;; esac
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-converted-level-host-XXXXXXXX");mkdir -p "$h/data/KXOfflineRPG" "$h/cfg" "$h/cache"
cp -- "$KX_M62_USERDIR/connection.json" "$KX_M62_USERDIR/slot-01.json" "$h/data/KXOfflineRPG/"
echo "Isolated home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/..";pwd)" -s tests/converted_accessory_level_host.gd -- --asset-root="$KX_SOURCE"
