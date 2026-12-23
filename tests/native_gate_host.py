"""Formal-role transition tests in a private disposable asset copy.

Original sample used only to create a real local character and to audit known gaps.
The three tiny maps, route rows and table ID suffixes here are original, explicitly synthetic fixtures.
No fixture data belongs in the customer's original directory.
"""
import argparse, os, shutil, struct, subprocess, tempfile
from pathlib import Path
from local_map_browser import png
def add(root):
    # New files only. Append private UTF-8/ASCII fixture rows to local copies, never hardlinks into input.
    for sub in ("map/map","map/puzzle","ani","data","ini"):
        (root/sub).mkdir(parents=True,exist_ok=True)
    for sid,closed in (("qxfixture_a",False),("qxfixture_b",True),("qxfixture_c",False)):
        w,h=8,8; m=bytearray(276+h*(6*w+4)+8)
        struct.pack_into("<I",m,0,1005);n=b"map/puzzle/qxfloor.pul";m[8:8+len(n)]=n;struct.pack_into("<II",m,268,w,h)
        if closed:
            for y in range(h):struct.pack_into("<H",m,276+y*(w*6+4)+3*6,1)
        (root/"map/map"/(sid+".dmap")).write_bytes(m)
    pul=bytearray(280);pul[:6]=b"PUZZLE";r=b"ani/qxfloor.ani";pul[8:8+len(r)]=r;struct.pack_into("<II4H",pul,264,2,2,0,65535,65535,65535)
    (root/"map/puzzle/qxfloor.pul").write_bytes(pul)
    (root/"ani/qxfloor.ani").write_text("[Puzzle0]\nFrame0=data/qxfloor.png\n")
    (root/"data/qxfloor.png").write_bytes(png((104,117,90,255)))
    A,B,X,C=91000001,91000002,91000003,91000004
    def append(name,content):
        p=root/"ini"/name;last=p.read_bytes() if p.exists() else b"";q=p.with_suffix(p.suffix+".qxfixture");q.write_bytes(last+b"\n"+content.encode("ascii"));q.replace(p)
    append("GameMap.dat","".join(f"[{i}]\nFile=map/map/{name}.dmap\n" for i,name in [(A,"qxfixture_a"),(B,"qxfixture_b"),(X,"qxfixture_b"),(C,"qxfixture_c")]))
    append("MapRelationInfo.ini","".join(f"[{d}-0]\nCellx={x}\nCelly={y}\nRouteAmount=1\nMapID0={to}\nRouteIndex0=0\n" for d,x,y,to in [(A,1,1,B),(B,1,5,A),(X,6,2,C),(C,5,5,X)]))
    append("Chgmap.ini",f"{A} 1 1 0 0 0\n{B} 1 5 0 0 0\n{X} 6 2 0 0 0\n{C} 5 5 0 0 0\n")
def run():
    p=argparse.ArgumentParser();p.add_argument("--godot",default="godot");p.add_argument("--source",type=Path,required=True);a=p.parse_args()
    source=a.source.resolve()
    assert (source/"ini"/"GameMap.dat").is_file()
    with tempfile.TemporaryDirectory(prefix="kx-taming-") as t:
        root=Path(t);local=root/"client"
        # This is a private *read-only* test-data view. Copy modified tables below,
        # never open a source hardlink for writing. Reject redirecting directory links.
        def clone_readonly(s,d):
            try:os.link(s,d);return d
            except OSError:return shutil.copyfile(s,d)
        shutil.copytree(source,local,symlinks=True,copy_function=clone_readonly)
        for name in ("ini","map","map/map","map/puzzle","ani","data"):
            if (local/name).is_symlink():raise RuntimeError("cannot generate fixture through symlink "+name)
        reserved=[local/"map/map"/(k+".dmap") for k in ("qxfixture_a","qxfixture_b","qxfixture_c")]
        reserved += [local/"map/puzzle/qxfloor.pul",local/"ani/qxfloor.ani",local/"data/qxfloor.png"]
        for k in ("GameMap.dat","MapRelationInfo.ini","Chgmap.ini"):
            p=local/"ini"/k;reserved.append(p.with_suffix(p.suffix+".qxfixture"))
            if p.is_symlink():raise RuntimeError("cannot edit a redirected fixture table")
        if any(p.exists() or p.is_symlink() for p in reserved):raise RuntimeError("reserved test names already present; no overwrite")
        add(local)
        env=dict(os.environ,HOME=t,XDG_DATA_HOME=str(root/"profile"),XDG_CONFIG_HOME=str(root/"config"),XDG_CACHE_HOME=str(root/"cache"),KX_TAMING_TMP=t)
        return subprocess.run([a.godot,"--headless","--audio-driver","Dummy","--path",str(Path(__file__).resolve().parents[1]),"-s","tests/native_gate_host.gd","--","--asset-root="+str(local),"--real-root="+str(source)],env=env,timeout=360).returncode
if __name__=="__main__":raise SystemExit(run())
