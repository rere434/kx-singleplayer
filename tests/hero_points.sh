#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
t=$(mktemp -d "${TMPDIR:-/tmp}/kx-points-XXXXXXXX")
export HOME="$t" XDG_DATA_HOME="$t/data" XDG_CACHE_HOME="$t/cache" XDG_CONFIG_HOME="$t/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/test_hero_points.gd -- "$@"
