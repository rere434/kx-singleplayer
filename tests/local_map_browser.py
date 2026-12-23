"""Builds original geometric fixtures; never modifies the selected client or the user's normal game slot."""
import argparse, json, os, struct, subprocess, tempfile, zlib
from pathlib import Path
def png(rgba):
    def chunk(tag, payload):
        return struct.pack('>I',len(payload))+tag+payload+struct.pack('>I',zlib.crc32(tag+payload)&0xffffffff)
    rgb=bytes(rgba);rows=b''.join(b'\0'+rgb*8 for _ in range(8))
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',8,8,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b'')
def make(root):
    root.mkdir();[(root/f).mkdir(parents=True) for f in ('ini','map/map','map/puzzle','ani','data')]
    dm=bytearray(276+8*(10*6+4)+8);struct.pack_into('<I',dm,0,1005);target=b'map/puzzle/fifth.pul';dm[8:8+len(target)]=target;struct.pack_into('<II',dm,268,10,8)
    for y in range(8):struct.pack_into('<H',dm,276+y*64+6*2,1)
    (root/'map/map/Fifth.DMAP').write_bytes(dm)
    def pul(name):
        p=bytearray(280);p[:6]=b'PUZZLE';ref=('ani/'+name+'.ani').encode();p[8:8+len(ref)]=ref;struct.pack_into('<II4H',p,264,2,2,0,1,0,65535);return p
    (root/'map/puzzle/fifth.pul').write_bytes(pul('fifth'))
    (root/'ani/fifth.ani').write_text('[Puzzle0]\nFrame0=data/floor.png\n[Puzzle1]\nFrame0=data/moss.png\n')
    (root/'data/floor.png').write_bytes(png((86,118,57,255)));(root/'data/moss.png').write_bytes(png((113,79,49,255)))
    (root/'map/map/invalid.dmap').write_bytes(b'not a supported map')
    bad=bytearray(dm);bad[8:268]=b'\0'*260;target=b'map/puzzle/broken.pul';bad[8:8+len(target)]=target;(root/'map/map/broken.dmap').write_bytes(bad)
    (root/'map/puzzle/broken.pul').write_bytes(pul('broken'));(root/'ani/broken.ani').write_text('[Puzzle0]\nFrame0=data/bad.png\n[Puzzle1]\nFrame0=data/floor.png\n');(root/'data/bad.png').write_bytes(b'not a real picture'*3)
    bad=bytearray(dm);tail=b'\0map/puzzle/no-layer.pul\0';bad.extend(tail);(root/'map/map/layergap.dmap').write_bytes(bad)
    dead=bytearray(dm)
    for y in range(8):
        for x in range(10):struct.pack_into('<H',dead,276+y*64+6*x,1)
    (root/'map/map/noexit.dmap').write_bytes(dead)
    (root/'ini/GameMap.dat').write_text('[81001]\nFile=map/map/fifth.dmap\n[81002]\nFile=map/map/Fifth.DMAP\n[81003]\nFile=map/map/absent.dmap\n[81004]\nFile=../../not-a-map.dmap\n[81005]\nFile=map/map/fifth.dmap\n[81005]\nFile=map/map/other.dmap\n',encoding='utf-8')
    (root/'ini/map.dat').write_text('81001 青苔坡 [青苔坡] 0\n81002 试炼山 [试炼山] 0\n81003 失落台 [失落台] 0\n',encoding='utf-8')
    extra=root.parent/'extra';(extra/'map/map').mkdir(parents=True);(extra/'map/map/extraonly.dmap').write_bytes(dm)
    only=root.parent/'tables';(only/'ini').mkdir(parents=True)
    for f in (root/'ini').iterdir():(only/'ini'/f.name).write_bytes(f.read_bytes())
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--godot',default='godot');ap.add_argument('--assets',type=Path);ap.add_argument('--supplement',type=Path);a=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix='kx-tour-test-') as t:
        r=Path(t);fixture=r/'fixture';make(fixture)
        env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(r/'local'),XDG_CONFIG_HOME=str(r/'config'),XDG_CACHE_HOME=str(r/'cache'))
        opts=[str(fixture),str(r/'extra'),str(r/'tables')]
        if a.assets:opts.extend([str(a.assets.resolve()),str(a.supplement.resolve()) if a.supplement else ''])
        subprocess.run([a.godot,'--headless','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/local_map_browser.gd','--',*opts],env=env,check=True,timeout=240)
if __name__=='__main__':main()
