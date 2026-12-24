"""Private ONLY: actual copied 5670 source tables plus explicitly AUTHOR checker
surfaces for source-coordinate tests. Never use these invented surfaces as KX art."""
from pathlib import Path
import struct,sys,shutil,zlib
src,home=(Path(x).resolve() for x in sys.argv[1:3])
extra=tuple(sys.argv[3:]);assert extra in ((),('--cemetery-route',),('--dragon-gate',))
assert home.parent==Path('/tmp') and home.name.startswith('kx-bulk-proof-')
dst=home/'authored-source';assert not dst.exists()
assert not any(x.name.casefold() in {'cemetery.dmap','newdesert.dmap','upgrade01.dmap'} for x in (src/'map/map').iterdir())
for rel in ('ini','ini_明文'):
    if (src/rel).is_dir():shutil.copytree(src/rel,dst/rel)
shutil.copyfile(src/'version.dat',dst/'version.dat')
def put(rel,b):
    p=dst/rel;assert not p.exists();p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
def chunk(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
def floor(name,w,h,pw,ph,color):
    tag='qa-authored-bulk-'+name
    d=bytearray(276+(6*w+4)*h+8);struct.pack_into('<I',d,0,1005)
    p=f'map/puzzle/{tag}.pul'.encode();d[8:8+len(p)]=p;struct.pack_into('<II',d,268,w,h)
    for y in range(h):
        for x in range(w):
            if x<8 or y<8 or x>=w-8 or y>=h-8:struct.pack_into('<H',d,276+y*(6*w+4)+x*6,1)
    put(f'map/map/{name}.dmap',d)
    b=bytearray(272+pw*ph*2);b[:6]=b'PUZZLE';p=f'ani/{tag}.ani'.encode();b[8:8+len(p)]=p;struct.pack_into('<II',b,264,pw,ph);put(f'map/puzzle/{tag}.pul',b)
    put(f'ani/{tag}.ani',f'[Puzzle0]\nFrame0=data/map/{tag}.png\n'.encode())
    colors=[color,tuple(min(255,z+50) for z in color)]
    rgb=b''.join(b'\0'+b''.join(bytes(colors[(x+y)%2]) for x in range(8)) for y in range(8))
    put(f'data/map/{tag}.png',b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',8,8,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(rgb))+chunk(b'IEND',b''))
floor('newdesert',250,260,64,48,(130,82,23))
floor('cemetery',220,220,60,44,(77,49,109))
if extra==('--cemetery-route',):floor('upgrade01',220,220,56,42,(58,88,42))
if extra==('--dragon-gate',):
    # Actual unique ancient cave from authorized original sample; private
    # copying only. Newdesert above is deliberately AUTHOR checker ground.
    for rel in ('map','ani','data/map'):
        if (src/rel).is_dir():shutil.copytree(src/rel,dst/rel,dirs_exist_ok=True)
    assert (src/'map/map/5topure05-01.dmap').read_bytes()==(dst/'map/map/5topure05-01.dmap').read_bytes()
print('AUTHORED checker only; dimensions/colors invented to contain actual original source coordinates.')
