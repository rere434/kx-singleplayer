#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# Must be an independently produced genuine QA slot containing a released
# ordinary captured firecloud; the test never alters the original file.
seed=
for arg in "$@"; do case "$arg" in --verified-slot=*) seed=${arg#*=};; esac; done
[ -n "$seed" ] && [ -f "$seed" ] || { echo "require --verified-slot=actual QA slot"; exit 2; }
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-offices-host-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
cp -- "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
export KX_PRESENTATION_MODE=fast
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/pet_offices_host.gd -- "$@"
