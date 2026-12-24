#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-field-tug-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
"${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/field_capture_tug_host.gd -- --play "$@"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/field_capture_tug_cold.gd -- --cold-slot="$h/data/KXOfflineRPG/slot-01.json"
