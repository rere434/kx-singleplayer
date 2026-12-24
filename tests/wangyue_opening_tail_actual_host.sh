#!/bin/sh
set -eu
: "${KX_EARNED_OPENING_PROFILE:?actual prior paid original grade IX}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m71-opening-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_EARNED_OPENING_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Testing actual opening in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/wangyue_opening_tail_actual_host.gd -- "$@"
