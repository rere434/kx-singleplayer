#!/bin/sh
set -eu
: "${KX_REAL_HEAVEN_GUIDE_PROFILE:?genuine earlier Earth19/170 file}"
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m78-heaven-guide-actual-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp "$KX_REAL_HEAVEN_GUIDE_PROFILE" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual guide 200 contribution exchange in $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/heaven_guide_exchange_actual_host.gd -- "$@"
