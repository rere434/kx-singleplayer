#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-space-earned-host-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/pet_space_earned_host.gd -- "$@"
