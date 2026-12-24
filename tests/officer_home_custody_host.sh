#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-officer-home-custody-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
# This historical scenario explicitly checks preview/cancel or rejected confirmation.
# New default one-click behavior is exercised separately by pet_fast_ui / bag_pet_book_host.
mkdir -p "$XDG_DATA_HOME/KXOfflineRPG"
printf '%s\n' '{"confirm_ordinary":true}' > "$XDG_DATA_HOME/KXOfflineRPG/interaction_policy.local.json"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" --script res://tests/officer_home_custody_host.gd -- "$@"
