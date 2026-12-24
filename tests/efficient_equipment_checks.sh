#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?local Godot 4.6}" "${KX_SOURCE:?5670 resource root}"
w=$(cd "$(dirname "$0")/..";pwd)
case "${1:-proof}" in
proof) h=$(mktemp -d "${TMPDIR:-/tmp}/kx-verified-equip-XXXXXXXX"); script=tests/efficient_equipment_proof.gd;;
paid) : "${KX_M63_USERDIR:?completed isolated M63 20-win QA slot}";h=$(mktemp -d "${TMPDIR:-/tmp}/kx-verified-equip-host-XXXXXXXX");script=tests/efficient_equipment_host.gd;mkdir -p "$h/data/KXOfflineRPG";cp -- "$KX_M63_USERDIR/connection.json" "$KX_M63_USERDIR/slot-01.json" "$h/data/KXOfflineRPG/";;
*) exit 2;;
esac
mkdir -p "$h/cfg" "$h/data" "$h/cache";echo "isolated QA home=$h"
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$w" -s "$script" -- --asset-root="$KX_SOURCE"
