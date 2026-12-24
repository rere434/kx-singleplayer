#!/bin/sh
set -eu
: "${KX_REAL_HIDDEN_PROFILE:?previous genuine Zen player archive}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.."; pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m77-hidden-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_HIDDEN_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual hidden optional course in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/local_hidden_defend_actual_host.gd -- "$@"
