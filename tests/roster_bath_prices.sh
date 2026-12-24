#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-bath-prices-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
for stage in live cold; do
 if [ "$stage" = cold ]; then set -- "$@" --cold; fi
 "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/roster_bath_prices.gd -- "$@"
done
