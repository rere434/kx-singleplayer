"""Independent synthetic city fixture. Never adds pretend city material to actual source."""
import argparse,os,shutil,struct,subprocess,tempfile
from pathlib import Path
from local_map_browser import png

p=argparse.ArgumentParser();p.add_argument("--assets",type=Path,required=True);p.add_argument("--supplement",type=Path,required=True);p.add_argument("--godot",default="godot")
a=p.parse_args()
with tempfile.TemporaryDirectory(prefix="kx-scroll-") as tmp:
    base=Path(tmp);root=base/"client"
    shutil.copytree(a.assets.resolve(),root,symlinks=False)
    files=[root/"map/map/centercity03.dmap",root/"map/puzzle/scroll_fixture.pul",root/"ani/scroll_fixture.ani",root/"data/scroll_fixture.png"]
    if any(x.exists() for x in files):raise ValueError("Original files exist; fixture refuses replacement")
    w,h=10,8
    data=bytearray(276+h*(6*w+4)+8);struct.pack_into("<I",data,0,1005)
    path=b"map/puzzle/scroll_fixture.pul";data[8:8+len(path)]=path;struct.pack_into("<II",data,268,w,h)
    files[0].write_bytes(data)
    data=bytearray(280);data[:6]=b"PUZZLE";path=b"ani/scroll_fixture.ani";data[8:8+len(path)]=path
    struct.pack_into("<II4H",data,264,2,2,0,0,0,0)
    files[1].write_bytes(data);files[2].write_text("[Puzzle0]\nFrame0=data/scroll_fixture.png\n");files[3].write_bytes(png((88,125,92,255)))
    env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=str(base/"data"),XDG_CONFIG_HOME=str(base/"config"),XDG_CACHE_HOME=str(base/"cache"))
    subprocess.run([a.godot,"--headless","--audio-driver","Dummy","--path",str(Path(__file__).resolve().parents[1]),"--script","res://tests/return_scroll_host.gd","--","--fixture","--asset-root="+str(root),"--supplement-root="+str(a.supplement.resolve())],env=env,check=True,timeout=240)
