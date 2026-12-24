#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-hero-cap-actual-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Actual independent cap host $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/hero_growth_limit_actual_host.gd -- "$@"
