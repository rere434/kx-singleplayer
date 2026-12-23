#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
for route in named legacy; do
 h=$(mktemp -d "${TMPDIR:-/tmp}/kx-created-school-XXXXXXXX")
 if [ "$route" = legacy ]; then set -- "$@" --legacy-route; fi
 HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/created_school_route.gd -- "$@"
done
