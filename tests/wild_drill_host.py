"""All writes go to a temporary duplicate of the user's resource root and a fresh slot. Never run client programs."""
import argparse, os, pathlib, shutil, subprocess, tempfile
from local_map_browser import make
from custom_field_host import skip_links_and_special
def main():
    a=argparse.ArgumentParser();a.add_argument('--assets',required=True,type=pathlib.Path);a.add_argument('--godot',default='godot');a.add_argument('--supplement',type=pathlib.Path)
    x=a.parse_args();project=pathlib.Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='kx-wild-drill-') as s:
        p=pathlib.Path(s);fixture=p/'src-fixture';make(fixture);root=p/'private-test';shutil.copytree(x.assets.resolve(),root,ignore=skip_links_and_special)
        for group in ('map','ani','data'):
            for f in (fixture/group).rglob('*'):
                if f.is_file():
                    out=root/f.relative_to(fixture)
                    if out.exists():raise RuntimeError('fixture collision: '+str(out))
                    out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(f,out)
        def add_ini(name,text):
            actual=next(f for f in (root/'ini').iterdir() if f.name.lower()==name.lower())
            # These source fixtures are appended to temporary copies, preserving the input's actual encoding.
            raw=actual.read_bytes()
            try: raw.decode('utf8'); enc='utf8'
            except UnicodeDecodeError: enc='gbk'
            actual.write_bytes(raw+b'\r\n'+text.replace('\n','\r\n').encode(enc)+b'\r\n')
        add_ini('GameMap.dat','[910001]\nFile=map/map/fifth.dmap')
        add_ini('MapDestination.ini','[10~14练功点]\nmapid=910001\ntype=12\npos=7,4\nmark=10~14练功点\nnpcid=0\n[草药区]\nmapid=910001\ntype=12\npos=5,4\nmark=草药区\nnpcid=0')
        args=['--asset-root='+str(root)]
        if x.supplement:args.append('--supplement-root='+str(x.supplement.resolve()))
        env=dict(os.environ,HOME=s,XDG_DATA_HOME=str(p/'data'),XDG_CONFIG_HOME=str(p/'cfg'),XDG_CACHE_HOME=str(p/'cache'))
        subprocess.run([x.godot,'--headless','--audio-driver','Dummy','--path',str(project),'--script','tests/wild_drill_host.gd','--',*args],env=env,check=True,timeout=190)
if __name__=='__main__': main()
