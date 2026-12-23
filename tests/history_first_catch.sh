#!/bin/sh
# Starts a genuinely earned first-victory local save in a new disposable profile.
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-revisit-qa-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
echo "Disposable history/capture profile: $h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/history_first_catch.gd -- "$@"
