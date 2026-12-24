"""Isolated authored city checker ground for UI transactions; not original art.
Copy actual private tables and pet portraits only into a new /tmp QA fixture.
Never execute any uploaded tool, copy private files into repository, or write
the supplied source tree.
"""
import pathlib, sys, shutil, struct
from local_map_browser import make
source,home=(pathlib.Path(x).resolve() for x in sys.argv[1:])
assert home.parent==pathlib.Path('/tmp') and home.name.startswith('kx-warehouse-ui-proof-')
target=home/'authored-source';assert not target.exists()
make(target)
w=h=476
d=bytearray(276+h*(w*6+4)+8);struct.pack_into('<I',d,0,1005)
ref=b'map/puzzle/fifth.pul';d[8:8+len(ref)]=ref;struct.pack_into('<II',d,268,w,h)
(target/'map/map/centercity03.dmap').write_bytes(d)
for rel in ('ini','ini_明文','data/eudemonface'):
    p=source/rel
    if p.is_dir():shutil.copytree(p,target/rel,dirs_exist_ok=True)
for rel in ('version.dat','ani/EudemonFace.ani'):
    dst=target/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(source/rel,dst)
print('AUTHORED checker city only; original actor/source tables copied privately; no formal player or art modification.')
