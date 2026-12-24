"""TEST ONLY: two plain authored floor grids with copied actual source tables.
Do not add these substitute grounds to a real installation. No player slot is copied.
"""
import struct, sys, zlib, shutil
from pathlib import Path
source, home = (Path(x).resolve() for x in sys.argv[1:])
assert home.parent == Path("/tmp") and home.name.startswith("kx-production-trip-")
dst = home / "authored-source"
assert not dst.exists()
assert not any(f.name.lower() in ("centercity03.dmap", "pet021.dmap") for f in (source / "map/map").iterdir())
for rel in ["version.dat", "ini/GameMap.dat", "ini/map.dat", "ini/MapDestination.ini", "ini/MapFlagNPC.ini", "ini/NpcID.dat", "ini/MapRelationInfo.ini", "ini/Chgmap.ini", "ini/RawMaterialsInfo.dat", "ini/CollectCfg.ini", "ini/CollectionEudemon.dat", "ini/EquipImprove.dat", "ini/sdb_tsv/ItemType.tsv"]:
    src = source / rel
    plain = source / ("ini_明文/" + rel[4:]) if rel.startswith("ini/") else src
    if plain.is_file(): src = plain
    assert src.is_file() and not src.is_symlink()
    target = dst / rel
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, target)

def put(rel, data):
    target = dst / rel
    assert not target.exists()
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)

def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind+data)&0xffffffff)

def authored(id_, w, h, pw, ph, region, palette):
    name = "qa-production-trip-authored-" + id_
    dm = bytearray(276 + (6*w+4)*h + 8)
    struct.pack_into("<I", dm, 0, 1005)
    v = f"map/puzzle/{name}.pul".encode()
    dm[8:8+len(v)] = v
    struct.pack_into("<II", dm, 268, w, h)
    x0,x1,y0,y1 = region
    for y in range(h):
        for x in range(w):
            if not (x0 <= x <= x1 and y0 <= y <= y1):
                struct.pack_into("<H", dm, 276+y*(6*w+4)+x*6, 1)
    put(f"map/map/{id_}.dmap", dm)
    b=bytearray(272+pw*ph*2); b[:6] = b"PUZZLE"
    v=f"ani/{name}.ani".encode(); b[8:8+len(v)]=v
    struct.pack_into("<II", b, 264, pw, ph)
    put(f"map/puzzle/{name}.pul", b)
    put(f"ani/{name}.ani", f"[Puzzle0]\nFrame0=data/map/{name}.png\n".encode())
    pix=b"".join(b"\0"+b"".join(bytes(palette[(x+y)%2]) for x in range(8)) for y in range(8))
    put(f"data/map/{name}.png", b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR",struct.pack(">IIBBBBB",8,8,8,2,0,0,0)) + chunk(b"IDAT",zlib.compress(pix)) + chunk(b"IEND",b""))

authored("centercity03",340,340,180,120,(140,300,140,300),[(105,63,105),(154,91,125)])
authored("pet021",80,80,60,48,(12,66,12,66),[(16,119,78),(44,161,106)])
print("AUTHORED two fixture grounds ONLY; copied actual text tables, no player slot or original map art.")
