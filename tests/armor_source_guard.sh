#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-armor-check-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "isolated route: $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/armor_source_guard.gd -- "$@"
