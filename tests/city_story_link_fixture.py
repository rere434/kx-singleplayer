"""TEST ONLY. Two visibly authored map tiles, original cave/table/slot bytes.
No original desert/city supplied, no actual original city reward may be committed.
"""
import json, shutil, struct, sys, zlib
from pathlib import Path

source, saved, home = (Path(x).resolve() for x in sys.argv[1:])
assert home.parent == Path("/tmp") and home.name.startswith("kx-city-route-proof-")
dst = home / "authored-source"
assert not dst.exists()
assert all(not (source / "map/map" / f"{id_}.dmap").exists() for id_ in ("newdesert", "centercity03"))
p = json.loads(saved.read_text())
assert p["world"]["map"] == "5topure05-01" and p["profile"]["native_handoff_v1"]["3600"]["phase"] == 2
shutil.copytree(source, dst, symlinks=True)


def put(rel, data):
    at = dst / rel
    assert not at.exists()
    at.parent.mkdir(parents=True, exist_ok=True)
    at.write_bytes(data)


def chunk(k, v):
    return struct.pack(">I", len(v)) + k + v + struct.pack(">I", zlib.crc32(k + v) & 0xffffffff)


def authored(id_, w, h, pw, ph, area, palette):
    name = "qa-city-two-leg-authored-" + id_
    dm = bytearray(276 + (6*w+4)*h + 8)
    struct.pack_into("<I", dm, 0, 1005)
    v = f"map/puzzle/{name}.pul".encode()
    dm[8:8+len(v)] = v
    struct.pack_into("<II", dm, 268, w, h)
    x0, x1, y0, y1 = area
    for y in range(h):
        for x in range(w):
            if not (x0 <= x <= x1 and y0 <= y <= y1):
                struct.pack_into("<H", dm, 276+y*(6*w+4)+x*6, 1)
    put(f"map/map/{id_}.dmap", dm)
    b = bytearray(272+pw*ph*2);b[:6] = b"PUZZLE"
    v = f"ani/{name}.ani".encode();b[8:8+len(v)] = v
    struct.pack_into("<II", b, 264, pw, ph)
    put(f"map/puzzle/{name}.pul", b)
    put(f"ani/{name}.ani", f"[Puzzle0]\nFrame0=data/map/{name}.png\n".encode())
    raw = b"".join(b"\0" + b"".join(bytes(palette[(x+y)%2]) for x in range(8)) for y in range(8))
    put(f"data/map/{name}.png", b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB",8,8,8,2,0,0,0)) + chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))


authored("newdesert",220,200,110,60,(56,207,45,187),[(33,127,80),(20,85,71)])
authored("centercity03",410,365,160,120,(300,395,180,355),[(118,54,88),(160,85,99)])
save = home / "data/KXOfflineRPG"
save.mkdir(parents=True, exist_ok=True)
(save/"slot-01.json").write_bytes(saved.read_bytes())
(save/"connection.json").write_text(json.dumps({"root":str(dst),"supplement":""}),encoding="utf-8")
print("AUTHORED two-leg desert AND city fixture. Actual cave/config/prior player unchanged; no original city/desert art.")
