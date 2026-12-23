#!/usr/bin/env bash
set -euo pipefail
P="$(cd "$(dirname "$0")/../.." && pwd)"
D="$(mktemp -d "${TMPDIR:-/tmp}/kx-native-support-XXXXXXXX")"
export KX_SUPPORT_TEST_HOME="$D" HOME="$D" XDG_DATA_HOME="$D/data" XDG_CONFIG_HOME="$D/config" XDG_CACHE_HOME="$D/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$P" --script res://tests/fx/penglai_host.gd -- "--asset-root=${1:?source root}" "--fx-cache=${2:?combined fx cache}"
