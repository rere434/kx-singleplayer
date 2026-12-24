#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-medal-source-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
for phase in live cold; do
  if [ "$phase" = cold ]; then set -- "$@" --cold; fi
  "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 30 --path "$p" --script res://tests/pet_stat_medals_host.gd -- "$@"
done
