"""Read only source directory. Same-size/mtime invalidation uses an owned disposable copy."""
from pathlib import Path
import argparse,os,sys,tempfile,shutil,subprocess
from personal_item_depot_host import locate,FILES
p=argparse.ArgumentParser();p.add_argument('--godot');p.add_argument('--assets',type=Path);p.add_argument('--mutate-private',type=Path);a=p.parse_args()
if a.mutate_private:
    root=a.mutate_private.resolve(); assert root.parent.name.startswith('kx-depot-source-cache-') and root.name=='fixture' and root.parent.parent==Path(tempfile.gettempdir()).resolve()
    target=locate(root,'ini/Helptxt.ini');old=target.stat();raw=target.read_bytes()
    for enc in ('gb18030','utf-8'):
        oldstr='40格物品'.encode(enc)
        if oldstr in raw:break
    else:raise ValueError('source phrase absent')
    new=raw.replace(oldstr,'41格物品'.encode(enc));assert len(new)==len(raw) and new!=raw;target.write_bytes(new);os.utime(target,ns=(old.st_atime_ns,old.st_mtime_ns));raise SystemExit(0)
if not a.godot or not a.assets:raise ValueError('--godot and --assets are required')
with tempfile.TemporaryDirectory(prefix='kx-depot-source-cache-') as t:
    base=a.assets.resolve();dst=Path(t)/'fixture'
    for rel in FILES:
        out=dst/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(locate(base,rel),out)
    env=dict(os.environ,HOME=t,XDG_DATA_HOME=t+'/data',XDG_CACHE_HOME=t+'/cache',XDG_CONFIG_HOME=t+'/config',KX_DEPOT_TEST_PY=sys.executable)
    subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',str(Path(__file__).resolve().parents[1]),'-s','tests/personal_item_depot_cache.gd','--',str(base),str(dst)],env=env,timeout=700,check=True)
