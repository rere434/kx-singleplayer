#!/bin/sh
set -eu
base=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-taming-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache" KX_TAMING_TMP="$d"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$base" --script res://tests/local_patrol_host.gd -- "$@"
