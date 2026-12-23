#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
h=$(mktemp -d "${TMPDIR:-/tmp}/kx-iron-guard-XXXXXXXX")
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
src=${1:?"pass your external plaintext 5670 root"}
export KX_IRON_FIXTURE="$h/limited"
for f in ini/shop.dat ini/weaponadjustbylook.ini ini/sdb_tsv/ItemType.tsv c3/weapon/420000.c3 c3/weapon/420000.dds c3/body/1001000100.c3 c3/0001/420/100.c3 c3/0001/420/401.c3;do
 mkdir -p "$KX_IRON_FIXTURE/$(dirname "$f")"
 cp -- "$src/$f" "$KX_IRON_FIXTURE/$f"
done
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/iron_weapon_guard.gd
