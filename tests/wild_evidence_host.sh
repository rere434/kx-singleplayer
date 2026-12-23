#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-wild-audit-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/wild_evidence_host.gd -- "$@"
