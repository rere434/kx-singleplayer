#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ] || [ ! -f "$1" ] || { [ "$2" != 1 ] && [ "$2" != 12 ]; }; then printf '%s\n' "Usage: $0 <legitimate earlier learned private isolated slot.json> <grade 1 or 12> --asset-root=... --supplement-root=... --fx-cache=..." >&2; exit 2; fi
seed="$1";grade="$2";shift 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-native-sword-host-fx-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_native_sword_fx_host.gd -- "--grade=$grade" "$@"
