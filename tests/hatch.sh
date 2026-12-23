#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-hatch-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
testscript=res://tests/hatch_logic.gd
for a in "$@"; do
 case "$a" in --host) testscript=res://tests/hatch_host.gd;; esac
done
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script "$testscript" -- "$@"
