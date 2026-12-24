#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-roster-bath-XXXXXXXX");seed=
for arg in "$@";do case "$arg" in --verified-slot=*) seed=${arg#*=};;esac;done
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
"${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/roster_bath_host.gd -- "$@"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/roster_bath_cold.gd -- --slot="$h/data/KXOfflineRPG/slot-01.json" --seed="$seed"
