#!/bin/sh
set -eu
case "${1:-}" in --prior-test-home=*) prior=${1#--prior-test-home=};shift;; *) echo "Provide the exact completed M53 isolated 25-win test home";exit 2;; esac
case "$prior" in /tmp/kx-combined-host-*) ;; *) echo "Not an isolated M53 test home";exit 2;; esac
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-donor-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
for name in slot-01.json connection.json;do
 [ -f "$prior/data/KXOfflineRPG/$name" ] && [ ! -L "$prior/data/KXOfflineRPG/$name" ]
 cp -- "$prior/data/KXOfflineRPG/$name" "$h/data/KXOfflineRPG/$name"
done
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
echo "TEST_HOME=$h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/equipment_ordinary_donor_host.gd -- "$@"
