"""TEST ONLY: two clearly authored checker floors, real copied table facts.
Do not add to a client/installation. No original terrain, no player slot,
no original art copied into the authored floors.
"""
import struct,sys,zlib,shutil
from pathlib import Path
src,home=(Path(x).resolve() for x in sys.argv[1:])
assert home.parent==Path("/tmp") and home.name.startswith("kx-culti-proof-")
dst=home/"authored-source"
assert not dst.exists()
assert not any(x.name.lower() in {"centercity03.dmap","bailing.dmap"} for x in (src/"map/map").iterdir())
for rel in ["version.dat","ini/GameMap.dat","ini/map.dat","ini/MapDestination.ini","ini/MapFlagNPC.ini","ini/NpcID.dat","ini/MapRelationInfo.ini","ini/Chgmap.ini","ini/Questinfo.dat","ini/QuestInfo2.dat","ini/sdb_tsv/ItemType.tsv","ini/EquipmentName.ini","ini/EquipImprove.dat","ini/EquipConvert.ini"]:
    actual=src/rel
    plain=src/("ini_明文/"+rel[4:]) if rel.startswith("ini/") else actual
    if plain.is_file():actual=plain
    assert actual.is_file() and not actual.is_symlink()
    out=dst/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(actual,out)
def put(rel,b):
    p=dst/rel;assert not p.exists()
    p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
def chunk(t,d):return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
def floor(name,w,h,pw,ph,rect,colors):
    tag="qa-cultivation-authored-"+name
    d=bytearray(276+(6*w+4)*h+8)
    struct.pack_into("<I",d,0,1005)
    p=f"map/puzzle/{tag}.pul".encode();d[8:8+len(p)]=p;struct.pack_into("<II",d,268,w,h)
    x0,x1,y0,y1=rect
    for y in range(h):
        for x in range(w):
            if not(x0<=x<=x1 and y0<=y<=y1):struct.pack_into("<H",d,276+y*(6*w+4)+x*6,1)
    put(f"map/map/{name}.dmap",d)
    b=bytearray(272+pw*ph*2);b[:6]=b"PUZZLE"
    p=f"ani/{tag}.ani".encode();b[8:8+len(p)]=p;struct.pack_into("<II",b,264,pw,ph)
    put(f"map/puzzle/{tag}.pul",b)
    put(f"ani/{tag}.ani",f"[Puzzle0]\nFrame0=data/map/{tag}.png\n".encode())
    rgb=b"".join(b"\0"+b"".join(bytes(colors[(x+y)%2]) for x in range(8)) for y in range(8))
    put(f"data/map/{tag}.png",b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",8,8,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(rgb))+chunk(b"IEND",b""))
floor("centercity03",476,476,110,75,(224,419,221,266),[(112,60,111),(160,100,130)])
floor("bailing",242,242,60,50,(45,139,68,136),[(10,110,70),(43,175,106)])
print("AUTHORED fixture only: original dimensions, plain checker surfaces and copied real source facts; not original maps or actual player receipts.")
