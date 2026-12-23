#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-role-create-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache" KX_CREATE_TMP="$d"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script res://tests/test_role_creation.gd -- "$@"
