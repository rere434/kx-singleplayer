#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-wear-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
export KX_WEAR_FIXTURE="$h/synthetic"
python3 "$p/tests/wear_display_fixture.py" "$KX_WEAR_FIXTURE"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/wear_display.gd
