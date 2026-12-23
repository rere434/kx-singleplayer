#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ] || [ ! -f "$1" ] || { [ "$2" != 2 ] && [ "$2" != 3 ]; }; then printf '%s\n' "Usage: $0 <legitimately earned isolated source slot.json> <school 2 or 3, 3 explicitly opts historical-guide mode> --asset-root=... --supplement-root=... --fx-cache=..." >&2; exit 2; fi
seed="$1";school="$2";shift 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-school-vital-layers-host-fx-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
if [ "$school" = 3 ]; then printf '%s\n' '{"shura_curse_mode":"guide_ordinary"}' > "$XDG_DATA_HOME/KXOfflineRPG/school_vital_skills.local.json"; fi
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_vital_fx_host.gd -- "--school=$school" "$@"
