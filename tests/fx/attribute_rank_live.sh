#!/bin/sh
set -eu
proj=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
seed="$1";shift
home=$(mktemp -d "${TMPDIR:-/tmp}/kx-attribute-native-rank-XXXXXXXX")
export HOME="$home" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_CACHE_HOME="$home/cache" KX_PRESENTATION_MODE=native
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$proj" -s tests/fx/attribute_rank_live.gd -- "$@"
