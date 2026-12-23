#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-taming-XXXXXXXX");root=$(mktemp -d "${TMPDIR:-/tmp}/kx-route-fixture-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache" KX_TAMING_TMP="$d" KX_ROUTES_FIXTURE="$root"
"${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script res://tests/arrival_city.gd
if [ "$#" -gt 0 ]; then exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$here" --script res://tests/arrival_host.gd -- "$@"; fi
