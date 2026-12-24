"""TEST ONLY: one authored physical checker floor, exact copied original NPC/quest tables.
No original map, images, player slot, or original source modification.
"""
import struct, sys, zlib, shutil
from pathlib import Path
src, home=(Path(x).resolve() for x in sys.argv[1:])
assert home.parent==Path('/tmp') and home.name.startswith('kx-tower-chest-proof-')
root=home/'authored-source'
assert not root.exists()
assert not any(x.name.lower()=='dragon.dmap' for x in (src/'map/map').iterdir())
for rel in ['ini/GameMap.dat','ini/map.dat','ini/MapDestination.ini','ini/MapFlagNPC.ini','ini/NpcID.dat','ini/MapRelationInfo.ini','ini/Chgmap.ini','ini/Questinfo.dat','ini/QuestInfo2.dat']:
    a=src/rel; clear=src/('ini_明文/'+rel[4:])
    if clear.is_file():a=clear
    assert a.is_file() and not a.is_symlink()
    out=root/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(a,out)
def put(rel,b):
    p=root/rel;p.parent.mkdir(parents=True,exist_ok=True)
    assert not p.exists();p.write_bytes(b)
def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
tag='qa-tower-chest-authored'
w=h=224
d=bytearray(276+(6*w+4)*h+8)
struct.pack_into('<I',d,0,1005);ref=f'map/puzzle/{tag}.pul'.encode();d[8:8+len(ref)]=ref;struct.pack_into('<II',d,268,w,h)
for y in range(h):
    for x in range(w):
        if not (100<=x<=140 and 105<=y<=147):struct.pack_into('<H',d,276+y*(6*w+4)+x*6,1)
put('map/map/dragon.dmap',d)
pw,ph=48,54
pul=bytearray(272+2*pw*ph);pul[:6]=b'PUZZLE';an=f'ani/{tag}.ani'.encode();pul[8:8+len(an)]=an;struct.pack_into('<II',pul,264,pw,ph)
put(f'map/puzzle/{tag}.pul',pul);put(f'ani/{tag}.ani',f'[Puzzle0]\nFrame0=data/map/{tag}.png\n'.encode())
rgb=b''.join(b'\0'+b''.join(bytes((45,101,161) if (x+y)%2 else (87,63,151)) for x in range(8)) for y in range(8))
put(f'data/map/{tag}.png',b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',8,8,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(rgb))+chunk(b'IEND',b''))
print(root)
