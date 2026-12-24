#!/bin/sh
set -eu
: "${KX_REAL_IMMORTAL_DAMAGE_PROFILE:?existing genuine same-school player archive}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m73-immortal-damage-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_IMMORTAL_DAMAGE_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing actual immortal damage in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/immortal_damage_actual_host.gd -- "$@"
