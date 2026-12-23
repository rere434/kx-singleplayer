#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-reward-tiger-host-XXXXXXXX")
if [ "${KX_EARNED_TEST_SLOT:-}" != "" ]; then
  mkdir -p "$h/data/KXOfflineRPG"
  cp "$KX_EARNED_TEST_SLOT" "$h/data/KXOfflineRPG/slot-01.json"
  set -- "$@" --resume-earned
fi
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/school_reward_tiger_ranks_host.gd -- "$@"
