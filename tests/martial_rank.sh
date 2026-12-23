#!/bin/sh
set -eu
script=martial_rank
case " $* " in *" --modes "*) script=martial_rank_modes;; *" --school="*) script=martial_rank_host;; esac
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-martial-rank-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CACHE_HOME="$h/cache" XDG_CONFIG_HOME="$h/config"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$(dirname "$0")/.." --script "res://tests/$script.gd" -- "$@"
