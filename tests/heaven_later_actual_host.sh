#!/bin/sh
set -eu
: "${KX_REAL_HEAVEN_LATER_PROFILE:?previous genuinely qualified first or later Heaven actual archive}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m79-heaven-later-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_HEAVEN_LATER_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "True later Heaven succession in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/heaven_later_actual_host.gd -- "$@"
