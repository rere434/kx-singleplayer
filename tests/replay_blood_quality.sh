#!/bin/sh
# Isolated replay of an existing earned 27-win slot. No original resource/slot is edited.
set -eu
: "${KX_EARNED_SLOT:?point to the actual 27-win worn UID3 save}"
: "${KX_ASSET_ROOT:?point to your unpacked asset directory}"
[ -f "$KX_EARNED_SLOT" ] && [ -d "$KX_ASSET_ROOT" ] || exit 2
src=$(cd "$KX_ASSET_ROOT" && pwd)
proj=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
home=$(mktemp -d "${TMPDIR:-/tmp}/kx-blood-quality-host-XXXXXXXX")
export HOME="$home" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_CACHE_HOME="$home/cache"
data="$XDG_DATA_HOME/KXOfflineRPG"; mkdir -p "$data"
cp -- "$KX_EARNED_SLOT" "$data/slot-01.json"
python3 -c 'import sys,json; json.dump(dict(root=sys.argv[2],supplement=""),open(sys.argv[1],"w"))' "$data/connection.json" "$src"
printf 'Isolated replay location: %s\n' "$home"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$proj" -s tests/blood_quality_host.gd -- "--asset-root=$src"
