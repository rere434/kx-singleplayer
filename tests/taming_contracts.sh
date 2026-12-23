#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-taming-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache" KX_TAMING_TMP="$d"
testscript=res://tests/test_taming_contracts.gd
if [ "${1:-}" = --host ]; then testscript=res://tests/taming_host.gd; shift; fi
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script "$testscript" -- "$@"
