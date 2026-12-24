#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${KX_IMMORTAL_TEST_SLOT:?Use a genuinely earned isolated learned+GP test slot only}"
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-immortal-thunder-fx-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
cp -- "$KX_IMMORTAL_TEST_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_immortal_thunder_fx_host.gd -- "$@"
