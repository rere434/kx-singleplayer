"""Synthetic city and hall only. Test automatic original-name/domain association and local transport.
No source geometry is invented in the real runtime; this fixture exists only in a temporary copy.
"""
import argparse, os, shutil, struct, subprocess, tempfile
from pathlib import Path
from local_map_browser import png

p=argparse.ArgumentParser()
p.add_argument("--assets",type=Path,required=True)
p.add_argument("--supplement",type=Path,required=True)
p.add_argument("--godot",default="godot")
a=p.parse_args()

def ignore(folder,names):
    b=Path(folder)
    return [n for n in names if (b/n).is_symlink() or not ((b/n).is_file() or (b/n).is_dir())]

def make_fixture(root):
    files=[root/"map/map/centercity03.dmap",root/"map/map/c-training.dmap",root/"map/puzzle/prof_test.pul",root/"ani/prof_test.ani",root/"data/prof_test.png"]
    if any(x.exists() for x in files):
        raise ValueError("Test fixture names conflict with installed original geometry; do not substitute.")
    for f in files[:2]:
        w,h=10,8
        data=bytearray(276+h*(6*w+4)+8);struct.pack_into("<I",data,0,1005)
        path=b"map/puzzle/prof_test.pul";data[8:8+len(path)]=path;struct.pack_into("<II",data,268,w,h)
        f.write_bytes(data)
    data=bytearray(280);data[:6]=b"PUZZLE";path=b"ani/prof_test.ani";data[8:8+len(path)]=path;struct.pack_into("<II4H",data,264,2,2,0,65535,65535,65535)
    files[2].write_bytes(data)
    files[3].write_text("[Puzzle0]\nFrame0=data/prof_test.png\n")
    files[4].write_bytes(png((92,102,90,255)))
    q=root/"ini/Questinfo.dat"
    raw=q.read_bytes()
    needle=b"8439 1000 0370 0228"
    if raw.count(needle)<2:raise ValueError("Actual source anchor no longer matches this sample fixture.")
    q.write_bytes(raw.replace(needle,b"8439 1000 0006 0004"))
with tempfile.TemporaryDirectory(prefix="kx-prof-host-") as t:
    base=Path(t);assets=base/"client"
    shutil.copytree(a.assets.resolve(),assets,ignore=ignore)
    make_fixture(assets)
    env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(base/"data"),XDG_CONFIG_HOME=str(base/"config"),XDG_CACHE_HOME=str(base/"cache"))
    subprocess.run([a.godot,"--headless","--audio-driver","Dummy","--path",str(Path(__file__).resolve().parents[1]),"--script","res://tests/profession_hall_host.gd","--","--fixture","--asset-root="+str(assets),"--supplement-root="+str(a.supplement.resolve())],env=env,check=True,timeout=230)
