#!/bin/sh
set -eu
base=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-bgqa-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
exec "${GODOT:-godot}" --headless --max-fps 60 --path "$base" --script res://tests/background_prepare.gd -- "$@"
