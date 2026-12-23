#!/bin/sh
set -eu
proj=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
isolation=$(mktemp -d "${TMPDIR:-/tmp}/kx-routes-ui-XXXXXXXX")
export HOME="$isolation" KX_ROUTES_UI_HOME="$isolation" XDG_DATA_HOME="$isolation/data" XDG_CACHE_HOME="$isolation/cache" XDG_CONFIG_HOME="$isolation/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$proj" -s tests/local_routes_ui.gd -- "$@"
