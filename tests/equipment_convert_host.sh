#!/bin/sh
# Copy only the intended prior QA slot; never use a player's save or modify it.
set -eu
case "${1:-}" in --prior-test-home=*) prior=${1#--prior-test-home=};shift;; *) echo 'Required: --prior-test-home=/tmp/kx-donor-host-... --asset-root=...';exit 2;; esac
case "$prior" in /tmp/kx-donor-host-*) ;; *) echo 'Supply the exact completed M55 QA home';exit 2;; esac
[ "$(realpath -- "$prior")" = "$prior" ] || exit 2
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-convert-host-XXXXXXXX")
mkdir -p "$h/data/KXOfflineRPG"
for f in slot-01.json connection.json;do
 src="$prior/data/KXOfflineRPG/$f"
 [ -f "$src" ] && [ "$(realpath -- "$src")" = "$src" ] || exit 2
 cp -- "$src" "$h/data/KXOfflineRPG/$f"
done
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" KX_PRESENTATION_MODE=fast
echo "TEST_HOME=$h"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 20 --path "$p" -s tests/equipment_convert_host.gd -- "$@"
