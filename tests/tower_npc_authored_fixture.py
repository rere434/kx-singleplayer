"""AUTHOR-ONLY checker lower and upper tower maps for live World transfer tests.
Uses real source text copies with distinct authored maps/graphics, not native
PUL/DMAP reproduction or real player files.
"""
import runpy,struct,zlib
from pathlib import Path
g=runpy.run_path(str(Path(__file__).with_name('tower_chest_authored_fixture.py')),run_name='__main__')
src,root,put,chunk=g['src'],g['root'],g['put'],g['chunk']
assert not any(x.name.lower()=='dragon-boss.dmap' for x in (src/'map/map').iterdir())
w=h=68;pw,ph=24,20;tag='qa-tower-npc-authored-top'
d=bytearray(276+(6*w+4)*h+8);struct.pack_into('<I',d,0,1005)
ref=f'map/puzzle/{tag}.pul'.encode();d[8:8+len(ref)]=ref;struct.pack_into('<II',d,268,w,h)
for y in range(h):
    for x in range(w):
        if not (20<=x<=53 and 20<=y<=53):struct.pack_into('<H',d,276+y*(6*w+4)+x*6,1)
put('map/map/dragon-boss.dmap',d)
pul=bytearray(272+2*pw*ph);pul[:6]=b'PUZZLE';an=f'ani/{tag}.ani'.encode();pul[8:8+len(an)]=an;struct.pack_into('<II',pul,264,pw,ph)
put(f'map/puzzle/{tag}.pul',pul);put(f'ani/{tag}.ani',f'[Puzzle0]\nFrame0=data/map/{tag}.png\n'.encode())
rgb=b''.join(b'\0'+b''.join(bytes((177,123,62) if (x+y)%2 else (78,135,91)) for x in range(8)) for y in range(8))
put(f'data/map/{tag}.png',b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',8,8,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(rgb))+chunk(b'IEND',b''))
print('AUTHOR ONLY TWO CHECKER MAPS',root)
