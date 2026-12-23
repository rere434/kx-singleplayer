#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-full-gear-addition-guard-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/full_gear_addition_guard.gd -- "$@"
