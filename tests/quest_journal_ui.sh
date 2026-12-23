#!/bin/sh
set -eu
proj=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
isolation=$(mktemp -d "${TMPDIR:-/tmp}/kx-journal-ui-XXXXXXXX")
export HOME="$isolation" KX_JOURNAL_UI_HOME="$isolation" XDG_DATA_HOME="$isolation/data" XDG_CACHE_HOME="$isolation/cache" XDG_CONFIG_HOME="$isolation/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
if [ "${KX_JOURNAL_GUI:-0}" = 1 ]; then
 exec "${GODOT:-godot}" --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --path "$proj" -s tests/quest_journal_ui.gd -- "$@"
fi
exec "${GODOT:-godot}" --headless --audio-driver Dummy --path "$proj" -s tests/quest_journal_ui.gd -- "$@"
