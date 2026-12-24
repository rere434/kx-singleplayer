#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
d=$(mktemp -d "${TMPDIR:-/tmp}/kx-mature-only-host-XXXXXXXX")
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
# Historical preview/cancel scenario uses optional ordinary confirmation.
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
printf '%s\n' '{"confirm_ordinary":true}' > "$XDG_DATA_HOME/KXOfflineRPG/interaction_policy.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$here" --script res://tests/mature_egg_appraisal_host.gd -- "$@"
