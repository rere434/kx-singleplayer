#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ] || [ ! -f "$1" ] || { [ "$2" != 3 ] && [ "$2" != 4 ]; }; then echo "Usage: $0 <legitimate isolated prior formal slot.json> <school 3 or 4> --asset-root=... --supplement-root=... --fx-cache=..." >&2;exit 2;fi
seed="$1";school="$2";shift 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-control-followups-host-fx-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_single_control_fx_host.gd -- "--school=$school" "$@"
