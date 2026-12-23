#!/bin/sh
set -eu
pr=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/kx-alchemy-XXXXXXXX")
export HOME="$tmp" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$pr" --script res://tests/test_alchemy.gd -- "$@"
