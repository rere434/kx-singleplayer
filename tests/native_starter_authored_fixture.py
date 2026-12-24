"""Developer-authored toy C3/DDS fixture only, no extracted game data or art.

Exercises the standard native starter positive path when the real user-owned
six body files are not on the cloud computer. Never use the root in play.
"""
from __future__ import annotations
import argparse
from pathlib import Path
import struct
import subprocess
import tempfile

HEADER = b"MAXFILE C3 00001"

def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack("<4sI", kind, len(data)) + data

def phy(name: str, flag: int) -> bytes:
    label = name.encode("ascii")
    buf = struct.pack("<I",len(label)) + label + struct.pack("<III",flag,3,0)
    for xyz, uv in [((0,0,0),(0,0)),((1,0,0),(1,0)),((0,0,-1),(0,1))]:
        buf += struct.pack("<6fIIff",*xyz,*uv,0,0,0,1,0)
    return chunk(b"PHY4",buf+struct.pack("<II3H",1,0,0,1,2))

def motion(bones: int, moving: bool) -> bytes:
    buf = struct.pack("<II4sI",bones,3,b"KKEY",2)
    for f in [0,2]:
        buf += struct.pack("<I",f)
        m = (1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,-f*.3 if moving else 0,1)
        buf += struct.pack("<16f",*m)*bones
    return chunk(b"MOTI",buf)

def generate(root: Path):
    (root/"ini").mkdir()
    (root/"version.dat").write_text("5670\n")
    columns=["0"]*81
    columns[0]="402700";columns[1]="AuthoredFixture";columns[79]=columns[80]="537"
    (root/"ini/EudemonType.ini").write_text("\t".join(columns)+"\n")
    (root/"ini/monstertype.ini").write_text("12345 ToyFixture 402700\n")
    (root/"ini/RoleCreateEudemonSel.dat").write_text("[@faction1]\n[402700]\narmor=000000 000010\n")
    folder=root/"c3/monster/537";folder.mkdir(parents=True)
    names=["v_test_%d"%i for i in range(8)]+["v_body"]
    phy_parts=[phy(n,2 if n=="v_body" else 1) for n in names]
    motions=[motion(69 if n=="v_body" else 1,n=="v_body") for n in names]
    (folder/"537000000.c3").write_bytes(HEADER+b"".join(phy_parts+motions))
    # Plain crafted 4x4 opaque-white DXT3 block. Original game texture not used.
    fourcc=int.from_bytes(b"DXT3","little")
    dds=[124,0x81007,4,4,16,0,0]+[0]*11+[32,4,fourcc,0,0,0,0,0]+[0x1000,0,0,0,0]
    (folder/"537000000.dds").write_bytes(b"DDS "+struct.pack("<31I",*dds)+b"\xff"*8+struct.pack("<HHI",0xffff,0,0))
    for code in (100,110,120,401,320,330):
        (folder/f"{code}.c3").write_bytes(HEADER+b"".join(motions))
    (root/"authored-wrong-order.c3").write_bytes(HEADER+b"".join(motions[-1:]+motions[:-1]))
    (root/"AUTHORED_FIXTURE_NOT_CLIENT.txt").write_text("All geometry, motion, data and texture are authored test placeholders. Not original media.")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--godot",required=True)
    args=p.parse_args()
    project=Path(__file__).resolve().parent.parent
    with tempfile.TemporaryDirectory(prefix="kx-authored-native-fixture-") as temp:
        root=Path(temp)/"fixture";root.mkdir()
        generate(root)
        return subprocess.run([args.godot,"--headless","--path",str(project),"--script","res://tests/native_starter_authored_fixture.gd","--",str(root)]).returncode

if __name__=="__main__":raise SystemExit(main())
