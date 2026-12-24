#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-god-power-host-XXXXXXXX")
: "${KX_ASCENDED_TEST_SLOT:?required actual isolated M52 ascended test save}"
mkdir -p "$h/data/KXOfflineRPG"
cp "$KX_ASCENDED_TEST_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/god_power_host.gd -- "$@"
