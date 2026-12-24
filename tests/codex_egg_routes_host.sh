#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-codex-route-host-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/codex_egg_routes_host.gd -- "$@"
