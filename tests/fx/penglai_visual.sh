#!/usr/bin/env bash
set -euo pipefail
P="$(cd "$(dirname "$0")/../.." && pwd)"
: "${GODOT:=godot}"
R="${1:?external source root}"; C="${2:?external combined effects cache}"
D="$(mktemp -d "${TMPDIR:-/tmp}/kx-penglai-visual-XXXXXXXX")"; mkdir -p "$D/home" "$D/demo/cache/atlases" "$D/demo/sound"
python3 - "$C" "$D/demo" <<'PY'
# Private QA fixture only. No original asset is transformed or passed off as recovered.
from pathlib import Path
import json,sys,wave,math,struct
from PIL import Image
src,dst=map(Path,sys.argv[1:]); key='200022:1'; r=json.loads((src/'effects.json').read_text())['routes'][key]
name=r['sounds']['attack']
with wave.open(str(dst/name),'wb') as w:
 w.setparams((1,2,8000,0,'NONE','not compressed'));w.writeframes(b''.join(struct.pack('<h',int(5000*math.sin(i*math.tau/16))) for i in range(800)))
im=Image.new('RGBA',(8,8),(230,60,170,200));im.save(dst/'cache/atlases/synthetic.webp',lossless=True)
g=dict(src='atlases/synthetic.webp',duration=4,frames=1,cols=1,cellW=8,cellH=8,displayW=8,screenScale=1,anchor=[.5,.5],fps=1)
(dst/'cache/effects.json').write_text(json.dumps(dict(version=1,routes={key:r},audio={name:name},groups={o['name']:g for o in r['groups']})))
PY
HOME="$D/home" XDG_DATA_HOME="$D/home" XDG_CONFIG_HOME="$D/home" XDG_CACHE_HOME="$D/home" "$GODOT" --headless --path "$P" --script res://tests/fx/penglai_visual.gd -- "$R" "$C" "$D/demo"
