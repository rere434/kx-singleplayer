#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-native-discovery-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
export KX_DISCOVERY_TMP="$d"
script=res://tests/test_native_discovery.gd
if [ "${1:-}" = "--host" ]; then script=res://tests/native_discovery_host.gd; shift; fi
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script "$script" -- "$@"
