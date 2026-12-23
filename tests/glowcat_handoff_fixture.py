"""Authored green-grid desert ONLY; no claim of original desert verification."""
import json
import shutil
import struct
import sys
import zlib
from pathlib import Path

source, saved, home = map(lambda p: Path(p).resolve(), sys.argv[1:])
dst=home/"source"
assert home.name.startswith("kx-glowcat-fixture-") and not any(dst.iterdir())
orig=json.loads(saved.read_text())["profile"]
assert orig["source_story_contract"]["stage"]==6 and orig["native_glowcat_bottle"]["phase"]==2
assert orig["native_glowcat_bottle"]["bag"]=={"2011201":1}
# source must be the real reduced sample, not an actual complete desert root
assert not any(p.name.lower()=="newdesert.dmap" for p in (source/"map/map").iterdir())
shutil.copytree(source,dst,dirs_exist_ok=True,symlinks=True)
w,h=200,150
def put(rel, data):
    p=dst/rel
    assert not p.exists()
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_bytes(data)
b=bytearray(276+(6*w+4)*h+8)
struct.pack_into("<I",b,0,1005);b[8:8+len(b"map/puzzle/qa-glowcat-desert.pul")]=b"map/puzzle/qa-glowcat-desert.pul"
struct.pack_into("<II",b,268,w,h)
for y in range(h):
    for x in range(w):
        if not (61<=x<=192 and 55<=y<=136):
            struct.pack_into("<H",b,276+y*(6*w+4)+x*6,1)
put("map/map/newdesert.dmap",b)
pw,ph=90,45
b=bytearray(272+pw*ph*2);b[:6]=b"PUZZLE";ani=b"ani/qa-glowcat-desert.ani";b[8:8+len(ani)]=ani
struct.pack_into("<II",b,264,pw,ph)
put("map/puzzle/qa-glowcat-desert.pul",b)
put("ani/qa-glowcat-desert.ani",b"[Puzzle0]\nFrame0=data/map/qa-glowcat-desert.png\n")
def chunk(k,d):return struct.pack(">I",len(d))+k+d+struct.pack(">I",zlib.crc32(k+d)&0xffffffff)
raw=b"".join(b"\0"+bytes([33,127,80])*4 for _ in range(4))
png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",4,4,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b"")
put("data/map/qa-glowcat-desert.png",png)
(home/"data/KXOfflineRPG/slot-01.json").write_bytes(saved.read_bytes())
print("AUTHORED DESERT FIXTURE: green 200x150 grid. All original client tables and actual cave preserved; not original desert.")
