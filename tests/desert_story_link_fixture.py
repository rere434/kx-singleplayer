"""Test ONLY: author a plainly labeled wire-grid desert, never original art."""
import json, shutil, struct, sys, zlib
from pathlib import Path
source, saved, home = (Path(x).resolve() for x in sys.argv[1:])
assert home.parent == Path("/tmp") and home.name.startswith("kx-desert-link-proof-")
dst=home/"authored-source"
assert not dst.exists()
assert not any(x.name.lower()=="newdesert.dmap" for x in (source/"map/map").iterdir())
before=json.loads(saved.read_text())
assert before["world"]["map"]=="5topure05-01"
shutil.copytree(source,dst,symlinks=True)
w,h=220,200
def put(rel,data):
    p=dst/rel
    assert not p.exists()
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_bytes(data)
b=bytearray(276+(6*w+4)*h+8)
struct.pack_into("<I",b,0,1005)
p=b"map/puzzle/qa-local-route-authored.pul"
b[8:8+len(p)]=p
struct.pack_into("<II",b,268,w,h)
for y in range(h):
    for x in range(w):
        if not (56<=x<=207 and 45<=y<=187):
            struct.pack_into("<H",b,276+y*(6*w+4)+x*6,1)
put("map/map/newdesert.dmap",b)
pw,ph=110,60
b=bytearray(272+pw*ph*2);b[:6]=b"PUZZLE"
p=b"ani/qa-local-route-authored.ani";b[8:8+len(p)]=p
struct.pack_into("<II",b,264,pw,ph)
put("map/puzzle/qa-local-route-authored.pul",b)
put("ani/qa-local-route-authored.ani",b"[Puzzle0]\nFrame0=data/map/qa-local-route-authored.png\n")
def chunk(k,v):return struct.pack(">I",len(v))+k+v+struct.pack(">I",zlib.crc32(k+v)&0xffffffff)
raw=b"".join(b"\0"+b"".join(bytes([33,127,80] if (x+y)%2 else [20,85,71]) for x in range(8)) for y in range(8))
put("data/map/qa-local-route-authored.png",b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",8,8,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))
(save_dir:=home/"data/KXOfflineRPG").mkdir(parents=True,exist_ok=True)
(save_dir/"slot-01.json").write_bytes(saved.read_bytes())
(save_dir/"connection.json").write_text(json.dumps({"root":str(dst),"supplement":""}),encoding="utf-8")
print("AUTHORED desert route fixture only; original cave/table inputs unchanged; no original desert.")
