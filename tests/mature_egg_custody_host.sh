#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-mature-custody-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CACHE_HOME="$h/cache" XDG_CONFIG_HOME="$h/config"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/mature_egg_custody_host.gd -- "$@"
