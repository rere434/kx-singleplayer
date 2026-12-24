#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-shura-souls-host-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
exec "${GODOT:-godot}" --headless --fixed-fps 20 --audio-driver Dummy --path "$p" --script res://tests/shura_souls_host.gd -- "$@"
