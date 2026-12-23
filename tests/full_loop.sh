#!/bin/sh
# Usage: GODOT=/path/to/godot sh tests/full_loop.sh --asset-root=/absolute/root --fx-cache=/absolute/local/cache [--supplement-root=/absolute/root]
set -eu
PROJECT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROFILE=$(mktemp -d "${TMPDIR:-/tmp}/kx-full-XXXXXXXX")
export KX_FULL_TEST_PROFILE="$PROFILE" HOME="$PROFILE" XDG_DATA_HOME="$PROFILE/data" XDG_CONFIG_HOME="$PROFILE/config" XDG_CACHE_HOME="$PROFILE/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
echo "Disposable test data: $PROFILE"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$PROJECT" --script res://tests/full_loop.gd -- "$@"
