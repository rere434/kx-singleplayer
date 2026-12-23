#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${TEST_EARNED_SLOT:?Set only to a private, legitimate isolated test slot from school_traps_host}"
test -f "$TEST_EARNED_SLOT"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-traps-host-fx-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
export KX_PRESENTATION_MODE=fast
mkdir -p "$h/data/KXOfflineRPG"
cp -- "$TEST_EARNED_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_trap_fx_host.gd -- "$@"
