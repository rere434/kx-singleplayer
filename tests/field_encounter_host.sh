#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-m13-field-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
entry=field_encounter_host
if [ "${1:-}" = "--tour" ]; then entry=field_tour_host; shift; fi
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script "res://tests/$entry.gd" -- "$@"
