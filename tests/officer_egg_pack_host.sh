#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-officer-egg-host-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$here" --script res://tests/officer_egg_pack_host.gd -- "$@"
