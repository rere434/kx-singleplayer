#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-native-variant-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/units/native_variant_probe.gd -- "$@"
