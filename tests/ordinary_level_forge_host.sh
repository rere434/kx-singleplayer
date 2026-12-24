#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 binary}" "${KX_SOURCE:?local 5670 root}" "${KX_M56_USERDIR:?existing post-M56 27-win user directory}"
work=$(mktemp -d "${TMPDIR:-/tmp}/kx-normal-forge-host-XXXXXXXX")
dir="$work/data/KXOfflineRPG"; mkdir -p "$dir" "$work/config" "$work/cache"
cp "$KX_M56_USERDIR/connection.json" "$KX_M56_USERDIR/slot-01.json" "$dir/"
printf 'QA isolated slot: %s\n' "$dir"
HOME="$work" XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache" KX_PRESENTATION_MODE=fast "$GODOT" --headless --audio-driver Dummy --fixed-fps 20 --path "$(cd "$(dirname "$0")/.." && pwd)" -s tests/ordinary_level_forge_host.gd -- --asset-root="$KX_SOURCE"
