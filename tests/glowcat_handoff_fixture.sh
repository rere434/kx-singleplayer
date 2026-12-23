#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# Inputs: actual private source directory and the M45A naturally earned
# isolated test slot. Make a NEW independent root; never mutate user resources.
asset=""
slot=""
supplement=""
for arg in "$@"; do
  case "$arg" in
    --asset-root=*) asset=${arg#*=};;
    --verified-slot=*) slot=${arg#*=};;
    --supplement-root=*) supplement=${arg#*=};;
    *) echo "unknown argument $arg" >&2; exit 2;;
  esac
done
[ -d "$asset" ] && [ -f "$slot" ] || exit 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-glowcat-fixture-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$h/source" "$XDG_DATA_HOME/KXOfflineRPG"
python3 "$p/tests/glowcat_handoff_fixture.py" "$asset" "$slot" "$h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/glowcat_handoff_fixture.gd -- --asset-root="$h/source" --supplement-root="$supplement"
