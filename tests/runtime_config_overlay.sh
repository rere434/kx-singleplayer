#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd);h=$(mktemp -d "${TMPDIR:-/tmp}/kx-runtime-overlay-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
mkdir -p "$h/layout/ini/sdb_tsv" "$h/layout/ini_明文/sdb_tsv" "$h/layout/ani" "$h/layout/ini/directorylink" "$h/layout/ini/wrongfolder" "$h/layout/ini_明文/CROSS.dat" "$h/layout/ini_明文/wrong.dat" "$h/layout/private"
# Synthetic test names confined to temporary directory, never modifying client originals.
for n in cross.dat wrong.dat linked.dat duplicate.dat directorylink/b.dat wrongfolder/b.dat ; do printf base > "$h/layout/ini/$n"; done
printf image > "$h/layout/ani/unchanged.ani"
printf other > "$h/layout/private/b.dat";printf collision > "$h/layout/ini_明文/cross.dat"
printf first > "$h/layout/ini_明文/duplicate.dat";printf second > "$h/layout/ini_明文/DUPLICATE.DAT"
printf wrong > "$h/layout/ini_明文/wrongfolder"
ln -s "$h/layout/private/b.dat" "$h/layout/ini_明文/linked.dat";ln -s "$h/layout/private" "$h/layout/ini_明文/directorylink"
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/runtime_config_overlay.gd -- "$@"
