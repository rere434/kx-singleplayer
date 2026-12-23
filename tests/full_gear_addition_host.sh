#!/bin/sh
set -eu
case "${1:-}" in
  --prior-test-home=*) prior=${1#--prior-test-home=};shift;;
  *) echo "Provide the completed isolated M39 test home via --prior-test-home=/tmp/kx-main-hand-quality-resume-...";exit 2;;
esac
case "${prior##*/}" in kx-main-hand-quality-resume-*|kx-main-hand-quality-host-*) ;; *) echo "Not an isolated M39 test home";exit 2;; esac
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-full-gear-addition-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
for name in slot-01.json connection.json;do
  cp -- "$prior/data/KXOfflineRPG/$name" "$h/data/KXOfflineRPG/$name"
done
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/cfg" XDG_CACHE_HOME="$h/cache"
echo "TEST_HOME=$h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" -s tests/full_gear_addition_host.gd -- "$@"
