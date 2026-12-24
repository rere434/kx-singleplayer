#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${KX_QUALIFIED_TEST_SLOT:?Use a genuinely earned isolated pre-ascension test slot only}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-formal-ascension-host-fx-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
cp -- "$KX_QUALIFIED_TEST_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=native
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/formal_disaster_visual_host.gd -- "$@"
