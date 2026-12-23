#!/bin/sh
set -eu
if [ "$#" -lt 1 ] || [ ! -f "$1" ]; then echo "Usage: $0 <legitimate isolated prior QA slot copy> --asset-root=... --supplement-root=..." >&2;exit 2;fi
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
original=$(realpath "$1");shift
before=$(sha256sum "$original"|cut -d' ' -f1)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-ice-draughts-resume-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG";cp -- "$original" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
rc=0
"${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/ice_draughts_resume.gd -- "$@" || rc=$?
test "$(sha256sum "$original"|cut -d' ' -f1)" = "$before"
printf 'PRIOR_ACTUAL_SLOT_UNCHANGED %s\n' "$before"
exit "$rc"
