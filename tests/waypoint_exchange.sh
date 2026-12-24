#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-handoff-home-XXXXXXXX")
f=$(mktemp -d "${TMPDIR:-/tmp}/kx-handoff-fixture-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_HANDOFF_FIXTURE="$f"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/waypoint_exchange.gd -- "$@"
