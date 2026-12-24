#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mode=$1; seed=$2; shift 2
[ "$mode" = food ] || [ "$mode" = eggs ] || exit 2
[ -s "$seed" ] || exit 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pet-fast-$mode-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"; cp "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/pet_fast_ui_host.gd -- --ui-mode="$mode" "$@"
