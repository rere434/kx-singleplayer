"""Creates original tiny collision fixtures only inside a temporary directory. Does not write a save."""
import argparse,os,struct,subprocess,tempfile
from pathlib import Path
def main():
    c=argparse.ArgumentParser();c.add_argument('--godot',default='godot');c.add_argument('--source',type=Path);a=c.parse_args()
    pr=Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='kx-double-map-') as tmp:
        r=Path(tmp)
        for n in ['ini','map/map','map/puzzle','ani','data']: (r/n).mkdir(parents=True,exist_ok=True)
        for number,name in [(810,'alpha'),(820,'beta'),(830,'gamma')]:
            buf=bytearray(276+5*(5*6+4)+8);struct.pack_into('<I',buf,0,1005);path=b'map/puzzle/fixture.pul';buf[8:8+len(path)]=path;struct.pack_into('<II',buf,268,5,5);
            if name=='gamma':struct.pack_into('<H',buf,276+2*(5*6+4)+1*6,1)
            (r/f'map/map/{name}.dmap').write_bytes(buf)
        buf=bytearray(280);buf[:6]=b'PUZZLE';ref=b'ani/fixture.ani';buf[8:8+len(ref)]=ref;struct.pack_into('<II4H',buf,264,2,2,0,65535,0,65535);(r/'map/puzzle/fixture.pul').write_bytes(buf)
        from local_map_browser import png
        (r/'data/fixture.png').write_bytes(png((75,115,94,255)))
        # A source-only second tile lets the tests break the origin without touching target.
        alpha=(r/'map/map/alpha.dmap').read_bytes();alpha=bytearray(alpha);alpha[8:268]=bytes(260);src=b'map/puzzle/source.pul';alpha[8:8+len(src)]=src;(r/'map/map/alpha.dmap').write_bytes(alpha)
        origin=bytearray(buf);origin[8:264]=bytes(256);src=b'ani/source.ani';origin[8:8+len(src)]=src;struct.pack_into('<4H',origin,272,0,1,0,1);(r/'map/puzzle/source.pul').write_bytes(origin)
        (r/'data/source-only.png').write_bytes(png((34,75,104,255)));(r/'ani/source.ani').write_text('[Puzzle0]\nFrame0=data/fixture.png\n[Puzzle1]\nFrame0=data/source-only.png\n')
        (r/'ani/fixture.ani').write_text('[Puzzle0]\nFrame0=data/fixture.png\n');(r/'ini/GameMap.dat').write_text('[810]\nFile=map/map/alpha.dmap\n[820]\nFile=map/map/beta.dmap\n[830]\nFile=map/map/gamma.dmap\n[840]\nFile=map/map/absent.dmap\n')
        (r/'ini/MapRelationInfo.ini').write_text('[810-0]\nCellx=1\nCelly=1\nRouteAmount=1\nMapID0=820\nRouteIndex0=0\n[820-0]\nCellx=3\nCelly=3\nRouteAmount=1\nMapID0=810\nRouteIndex0=0\n')
        (r/'ini/Chgmap.ini').write_text('810 1 1 0 0 0\n820 3 3 0 0 0\n')
        with (r/'ini/MapRelationInfo.ini').open('a') as f:
            for x,y,dom in [(2,1,830),(3,1,840)]:
                f.write(f"[810-{x}]\nCellx={x}\nCelly={y}\nRouteAmount=1\nMapID0={dom}\nRouteIndex0=0\n[{dom}-0]\nCellx=1\nCelly=2\nRouteAmount=1\nMapID0=810\nRouteIndex0={x}\n")
        with (r/'ini/Chgmap.ini').open('a') as f:f.write("810 2 1 0 0 0\n830 1 2 0 0 0\n810 3 1 0 0 0\n840 1 2 0 0 0\n")
        env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=str(r/'data'),XDG_CACHE_HOME=str(r/'cache'),XDG_CONFIG_HOME=str(r/'config'))
        argv=[a.godot,'--headless','--path',str(pr),'-s','tests/world_transfer.gd','--',tmp]+([str(a.source.resolve())] if a.source else [])
        return subprocess.run(argv,env=env).returncode
if __name__=='__main__':raise SystemExit(main())
