#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 executable}" "${KX_SOURCE:?local source root}" "${KX_M66_USERDIR:?isolated 22-win checkpoint folder}"
root=$(cd "$(dirname "$0")/..";pwd); h=$(mktemp -d "${TMPDIR:-/tmp}/kx-pair-tuning-XXXXXXXX")
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache" "$GODOT" --headless --audio-driver Dummy --path "$root" -s tests/paired_tuning_guard.gd
