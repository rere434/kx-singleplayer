#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 1 ] || [ ! -f "$1" ]; then printf '%s\n' "Usage: $0 <legitimately learned isolated healing ranks slot.json> --asset-root=... --supplement-root=... --fx-cache=..." >&2; exit 2; fi
seed="$1";shift
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-school-healing-ranks-host-fx-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_healing_ranks_fx_host.gd -- "$@"
