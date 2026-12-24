#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-cage-capacity-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
"${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/capture_cage_capacity_host.gd -- "$@"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/capture_cage_capacity_cold.gd -- "$@"
