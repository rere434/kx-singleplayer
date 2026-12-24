#!/bin/sh
set -eu
: "${KX_EARNED_CURSE_PROFILE:?actual previous same-school earned test slot}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m65-ghost-curse-host-XXXXXXXX"); mkdir -p "$h/data/KXOfflineRPG"
cp "$KX_EARNED_CURSE_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing actual school in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/shura_ghost_curse_host.gd -- "$@"
