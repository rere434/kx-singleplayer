#!/bin/sh
set -eu
project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/kx-sparring-XXXXXXXX")
export HOME="$tmp" KX_SPARRING_TEST_ROOT="$tmp" XDG_DATA_HOME="$tmp/data" XDG_CACHE_HOME="$tmp/cache" XDG_CONFIG_HOME="$tmp/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$project" --script res://tests/sparring_play.gd -- "$@"
