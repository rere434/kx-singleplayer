#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
for a in penglai_ranks penglai_ranks_host penglai_rank_modes; do
 d=$(mktemp -d "${TMPDIR:-/tmp}/kx-penglai-XXXXXXXX")
 HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/cfg" XDG_CACHE_HOME="$d/cache" "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/"$a".gd -- "$@"
done
