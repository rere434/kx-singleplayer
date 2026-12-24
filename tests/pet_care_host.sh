#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pet-care-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
# Historical preview/cancel regression exercises explicit optional confirmation.
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
printf '%s\n' '{"confirm_ordinary":true}' > "$XDG_DATA_HOME/KXOfflineRPG/interaction_policy.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/pet_care_host.gd -- --play "$@"
