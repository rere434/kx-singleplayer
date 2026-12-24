#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ -s "$1" ] || exit 2
seed=$1; shift
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-dao-reflect-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"; cp "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
printf '%s\n' '{"points_per_win":8500}' > "$XDG_DATA_HOME/KXOfflineRPG/pet_core_training.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/earned_dao_reflect_host.gd -- "$@"
