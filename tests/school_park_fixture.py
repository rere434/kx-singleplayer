"""Private QA only: three AUTHORED checker floors, real copied source tables/portraits.
No original city/school textures or actual player state are created by this script.
"""
import struct,sys,zlib,shutil
from pathlib import Path
src,dsthome=(Path(x).resolve() for x in sys.argv[1:])
assert dsthome.parent==Path('/tmp') and dsthome.name.startswith('kx-park-proof-')
dst=dsthome/'authored-source';assert not dst.exists()
assert not any(x.name.lower() in {'centercity03.dmap','religion003.dmap','pet-shu.dmap'} for x in (src/'map/map').iterdir())
# Real private source, not distributed; detached copies so fixture never writes original.
for d in ('ini','data/eudemonface'):
    target=dst/d;target.parent.mkdir(parents=True,exist_ok=True);shutil.copytree(src/d,target)
for rel in ('version.dat','ani/EudemonFace.ani'):
    p=dst/rel;p.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src/rel,p)
if (src/'ini_明文').is_dir():shutil.copytree(src/'ini_明文',dst/'ini_明文')
def put(rel,b):
    p=dst/rel;assert not p.exists();p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
def floor(name,w,h,pw,ph,rect,colors):
    tag='qa-park-authored-'+name
    d=bytearray(276+(6*w+4)*h+8);struct.pack_into('<I',d,0,1005)
    p=f'map/puzzle/{tag}.pul'.encode();d[8:8+len(p)]=p;struct.pack_into('<II',d,268,w,h)
    x0,x1,y0,y1=rect
    for y in range(h):
        for x in range(w):
            if not(x0<=x<=x1 and y0<=y<=y1):struct.pack_into('<H',d,276+y*(6*w+4)+x*6,1)
    put(f'map/map/{name}.dmap',d)
    b=bytearray(272+pw*ph*2);b[:6]=b'PUZZLE';p=f'ani/{tag}.ani'.encode();b[8:8+len(p)]=p;struct.pack_into('<II',b,264,pw,ph);put(f'map/puzzle/{tag}.pul',b)
    put(f'ani/{tag}.ani',f'[Puzzle0]\nFrame0=data/map/{tag}.png\n'.encode())
    rgb=b''.join(b'\0'+b''.join(bytes(colors[(x+y)%2]) for x in range(8)) for y in range(8))
    put(f'data/map/{tag}.png',b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',8,8,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(rgb))+chunk(b'IEND',b''))
floor('centercity03',476,476,110,75,(221,419,195,275),[(112,60,111),(160,100,130)])
floor('religion003',140,140,50,40,(25,121,30,120),[(10,110,70),(43,175,106)])
floor('pet-shu',120,120,50,40,(25,95,30,112),[(85,60,25),(135,130,55)])
print('AUTHORED fixture only: private real tables/portraits, invented checker surfaces, no original maps or real player receipts.')
