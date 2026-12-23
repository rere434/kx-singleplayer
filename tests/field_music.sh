#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-field-music-XXXXXXXX")
export HOME="$d" XDG_CONFIG_HOME="$d/config" XDG_DATA_HOME="$d/data" XDG_CACHE_HOME="$d/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/field_music.gd -- "$1"
