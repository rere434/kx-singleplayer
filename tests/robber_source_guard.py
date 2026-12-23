#!/usr/bin/env python3
"""Real 3603 source + separate disposable negatives. Never edit the input root."""
import argparse,os,shutil,subprocess,tempfile,re
from pathlib import Path
P=Path(__file__).resolve().parents[1]
FILES=["ini/Questinfo.dat","ini/QuestInfo2.dat","ini/GameMap.dat","ini/MapFlagNPC.ini","map/map/5topure05-01.dmap"]
def main():
    cli=argparse.ArgumentParser(description=__doc__);cli.add_argument("--asset-root",type=Path,required=True);cli.add_argument("--godot",default=os.environ.get("GODOT","godot"));args=cli.parse_args()
    root=args.asset_root.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="kx-robber-guard-") as d:
        d=Path(d);source=d/"source";source.mkdir()
        for rel in FILES:
            f=root
            for part in rel.split("/"):
                f=f/part
                if f.is_symlink():raise ValueError("redirected source not eligible")
            out=source/rel;out.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(f,out)
        p=source/"ini/Questinfo.dat";raw=p.read_bytes()
        m=re.search(rb"(?mi)^\[quest_id:3603\]\s*\n(.*?)(?=\r?\n\[|\Z)",raw,re.S)
        if not m or b"13235" not in m.group() or b"4979 0 1 1" not in m.group():raise ValueError("expected actual source row missing")
        (d/"changed.txt").write_bytes(raw[:m.start()]+m.group().replace(b"13235",b"13236",1)+raw[m.end():])
        (d/"opaque.txt").write_bytes(raw[:m.start()]+m.group().replace(b"4979 0 1 1",b"4979 9 1 1",1)+raw[m.end():])
        h=d/"home";h.mkdir();env={**os.environ,"HOME":str(h),"XDG_DATA_HOME":str(h/"data"),"XDG_CONFIG_HOME":str(h/"config"),"XDG_CACHE_HOME":str(h/"cache")}
        return subprocess.run([args.godot,"--headless","--audio-driver","Dummy","--path",str(P),"-s","res://tests/robber_source_guard.gd","--",str(root),str(d)],env=env,timeout=150).returncode
if __name__=="__main__":raise SystemExit(main())
