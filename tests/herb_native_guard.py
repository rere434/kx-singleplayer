"""Add a single simulated herb destination to a disposable copy of real input.
Never fake missing 509 by copying a different monster, or modify the user's original files."""
import argparse, os, pathlib, shutil, subprocess, tempfile

a=argparse.ArgumentParser()
a.add_argument("--assets",required=True,type=pathlib.Path)
a.add_argument("--supplement",required=True,type=pathlib.Path)
a.add_argument("--godot",default="godot")
x=a.parse_args()
repo=pathlib.Path(__file__).resolve().parents[1]
def ignore(where,names):
    base=pathlib.Path(where)
    return [n for n in names if (base/n).is_symlink() or not ((base/n).is_dir() or (base/n).is_file())]
with tempfile.TemporaryDirectory(prefix="kx-herb-fixture-") as d:
    h=pathlib.Path(d)
    assets=h/"assets"
    shutil.copytree(x.assets.resolve(),assets,ignore=ignore)
    path=assets/"ini/MapDestination.ini"
    data=path.read_bytes()
    try: data.decode("utf-8"); enc="utf-8"
    except UnicodeDecodeError: enc="gbk"
    with path.open("ab") as f:
        f.write("\r\n[草药区]\r\nmapid=10089\r\ntype=12\r\npos=49,46\r\nmark=草药区。\r\nnpcid=0\r\n".encode(enc))
    env=dict(os.environ,HOME=d,XDG_DATA_HOME=str(h/"data"),XDG_CACHE_HOME=str(h/"cache"),XDG_CONFIG_HOME=str(h/"config"))
    subprocess.run([x.godot,"--headless","--audio-driver","Dummy","--path",str(repo),"--script","res://tests/herb_native_guard.gd","--","--asset-root="+str(assets),"--supplement-root="+str(x.supplement.resolve())],env=env,check=True,timeout=120)
