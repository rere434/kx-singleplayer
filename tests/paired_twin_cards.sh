#!/usr/bin/env bash
set -euo pipefail
: "${GODOT:?Godot 4.6 executable}" "${KX_SOURCE:?local 5670 resource root}" "${KX_M68_USERDIR:?isolated 24-win paired-twins test data path}"
root=$(cd "$(dirname "$0")/..";pwd)
home=$(mktemp -d "${TMPDIR:-/tmp}/kx-twin-cards-XXXXXXXX")
HOME="$home" XDG_CONFIG_HOME="$home/cfg" XDG_DATA_HOME="$home/data" XDG_CACHE_HOME="$home/cache" "$GODOT" --headless --audio-driver Dummy --path "$root" -s tests/paired_twin_cards.gd
