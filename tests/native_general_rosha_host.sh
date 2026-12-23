#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
seed=
for a in "$@";do case "$a" in --verified-slot=*) seed=${a#*=};; esac;done
[ -n "$seed" ] && [ -f "$seed" ] || exit 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-native-general-rosha-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG";cp "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/native_general_rosha_host.gd -- "$@"
