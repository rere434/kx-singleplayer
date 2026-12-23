#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${TEST_EARNED_SLOT:?Use a genuine isolated learned fixture only}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-assist-render-capture-hurricane-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
mkdir -p "$h/data/KXOfflineRPG"
cp -- "$TEST_EARNED_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/hurricane_actual_main_fx_host.gd -- "$@"
