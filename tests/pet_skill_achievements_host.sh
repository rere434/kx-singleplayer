#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
seed=$1; shift
[ -s "$seed" ] || exit 2
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pet-skill-awards-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"; cp "$seed" "$XDG_DATA_HOME/KXOfflineRPG/slot-01.json"
# This historical scenario explicitly checks preview/cancel or rejected confirmation.
# New default one-click behavior is exercised separately by pet_fast_ui / bag_pet_book_host.
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
printf '%s\n' '{"confirm_ordinary":true}' > "$XDG_DATA_HOME/KXOfflineRPG/interaction_policy.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/pet_skill_achievements_host.gd -- "$@"
