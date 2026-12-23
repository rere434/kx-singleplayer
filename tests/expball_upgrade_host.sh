#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "$#" -lt 2 ] || [ ! -f "$1" ]; then echo "Usage: $0 <prior-M37-real-QA-slot-copy-source> --asset-root=... --supplement-root=..." >&2;exit 2;fi
old=$1;shift
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-expball-upgrade-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$old" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/expball_upgrade_host.gd -- --play "$@"
