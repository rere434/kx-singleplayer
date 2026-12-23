#!/bin/sh
set -eu
case "${1:-}" in --prior-test-home=*) prior=${1#--prior-test-home=};shift;; *) echo "Provide exact M43C completed isolated test";exit 2;; esac
case "$prior" in /tmp/kx-high-weapon-host-*) ;; *) echo "Not a temporary M43C test home";exit 2;; esac
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-addition-twelve-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
for name in slot-01.json connection.json;do
 [ ! -L "$prior/data/KXOfflineRPG/$name" ]
 cp -- "$prior/data/KXOfflineRPG/$name" "$h/data/KXOfflineRPG/$name"
done
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
echo "TEST_HOME=$h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/ordinary_addition_twelve_host.gd -- "$@"
