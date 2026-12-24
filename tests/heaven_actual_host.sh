#!/bin/sh
set -eu
: "${KX_REAL_HEAVEN_PROFILE:?existing genuine prior M75 player archive, never edited}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m76-heaven-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_HEAVEN_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "True actual first heaven sequence inside $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/heaven_actual_host.gd -- "$@"
