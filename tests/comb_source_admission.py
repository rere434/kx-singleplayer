#!/usr/bin/env python3
"""3560 source gates. All modifications happen to disposable TEST copies.
The synthetic look481 geometry uses the user's existing look400 as TEST geometry;
it is NOT the original 481 model and is never part of the game/project."""
import argparse,os,shutil,subprocess,tempfile,re
from pathlib import Path
P=Path(__file__).resolve().parents[1]
FILES=["ini/Questinfo.dat","ini/QuestInfo2.dat","ini/GameMap.dat","ini/MapFlagNPC.ini","ini/monstertype.ini","ini/EudemonType.ini","ini/sdb_tsv/ItemType.tsv","ani/EudemonFace.ani","ani/ItemMinIcon.Ani","data/eudemonface/10481.dds","data/eudemonface/00481.dds","map/map/5topure05-01.dmap"]
def ordinary(src,rel):
    p=src
    for part in rel.split("/"):
        p=p/part
        if p.is_symlink():raise ValueError("fixture input may not be redirected: "+rel)
    if not p.is_file():raise ValueError("missing actual test source: "+rel)
    return p
def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument("--asset-root",type=Path,required=True);a.add_argument("--godot",default=os.environ.get("GODOT","godot"));args=a.parse_args()
    root=args.asset_root.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="kx-comb-source-") as t:
        t=Path(t);q=t/"source";q.mkdir()
        for rel in FILES:
            p=q/rel;p.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(ordinary(root,rel),p)
        (q/"fixture-note.txt").write_text("DISPOSABLE TEST COPY; look400 reused only to exercise native admission\n")
        # Make source-specific negative controls independently, never edit the actual input.
        for key in ["wrongface","duplicatemob","duplicatequest","native"]:
            shutil.copytree(q,t/key)
        p=t/"wrongface/ani/EudemonFace.ani";raw=p.read_bytes()
        m=re.search(rb"(?mi)^\[Face481\]\s*\n(.*?)(?=\r?\n\[|\Z)",raw,re.S)
        if not m or b"10481.dds" not in m.group():raise ValueError("exact Face481 fixture precondition not met")
        fixed=m.group().replace(b"10481.dds",b"00481.dds",1);p.write_bytes(raw[:m.start()]+fixed+raw[m.end():])
        p=t/"duplicatemob/ini/monstertype.ini";raw=p.read_bytes()
        line=next(x for x in raw.splitlines() if x.split()[:1]==[b"23846"]);p.write_bytes(raw+b"\r\n"+line+b"\r\n")
        p=t/"duplicatequest/ini/QuestInfo2.dat";p.write_bytes(p.read_bytes()+b"\r\n[quest_id:3560]\r\n")
        nat=t/"native"/"c3/monster/481";nat.mkdir(parents=True)
        for n in ["1.c3","1.dds","100.c3","110.c3","120.c3","401.c3","320.c3","330.c3","520.c3"]:
            shutil.copyfile(ordinary(root,"c3/monster/400/"+n),nat/n)
        home=t/"home";home.mkdir()
        env={**os.environ,"HOME":str(home),"XDG_DATA_HOME":str(home/"data"),"XDG_CONFIG_HOME":str(home/"config"),"XDG_CACHE_HOME":str(home/"cache")}
        return subprocess.run([args.godot,"--headless","--audio-driver","Dummy","--path",str(P),"--script","res://tests/comb_source_admission.gd","--",str(root),str(t)],env=env,timeout=180).returncode
if __name__=="__main__":raise SystemExit(main())
