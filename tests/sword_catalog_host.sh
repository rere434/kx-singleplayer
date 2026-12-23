#!/bin/sh
set -eu
p=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
src=$(realpath "${1:?expanded external source root}")
sup=$(realpath "${2:?old map supplement root}")
save=$(realpath "${3:?real earned female Shushan save with iron, >=Lv11, >=124 silver, >=1 ordinary win}")
for mode in original synthetic;do
  h=$(mktemp -d "${TMPDIR:-/tmp}/kx-sword-catalog-XXXXXXXX")
  mkdir -p "$h/data/KXOfflineRPG" "$h/cache" "$h/config"
  cp -- "$save" "$h/data/KXOfflineRPG/slot-01.json"
  source="$src"; flag=""
  if [ "$mode" = synthetic ];then
    # Only the link file is changed; ensure it is a separate file before editing.
    source="$h/synthetic-source";cp -al "$src" "$source"
    map="$source/ini/weaponadjustbylook.ini"
    cp -- "$map" "$map.qa-new"
    printf '\n420010.1=420010\n' >> "$map.qa-new"
    mv -- "$map.qa-new" "$map";flag="--qa-synthetic-link"
  fi
  echo "isolated ${mode} QA: $h"
  HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" "${GODOT:-godot}" --headless --audio-driver Dummy --path "$p" --script res://tests/sword_catalog_host.gd -- --play --save-slot=1 --asset-root="$source" --supplement-root="$sup" $flag
done
