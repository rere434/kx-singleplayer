#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ] || [ ! -f "$1" ]; then echo "Usage: $0 <real prior M38 QA slot> --asset-root=... --supplement-root=..." >&2;exit 2;fi
old=$1;shift
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-body-ball-upgrade-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$old" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
# Restore the known, isolated prior test hero-XP pacing; no profile edits.
printf '%s\n' '{"level_xp":10}' > "$XDG_DATA_HOME/KXOfflineRPG/rules.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/body_expball_upgrade.gd -- --play "$@"
