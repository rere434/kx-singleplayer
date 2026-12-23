#!/usr/bin/env python3
"""Independent natural-start admission test. Only the geometry of the user's existing
sea lion is reused as a TEST FIXTURE under 400; new metadata is fictional, not a new
original species or a claim to possess the missing crocodile/A-Di-Da-S original."""
import argparse,os,shutil,subprocess,tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[1]
SID=b"98765432";EGG=b"908070601";NAME=b"AutoFixture";MONSTER=b"987654321"
def unique(rows,predicate):
    found=[x for x in rows if predicate(x)]
    if len(found)!=1:raise ValueError("fixture template row ambiguous")
    return found[0]
def put(root,rel,raw):
    p=root/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
def ordinary(root,rel):
    path=root
    for part in rel.split("/"):
        path=path/part
        if path.is_symlink():raise ValueError("fixture source must be ordinary plain files")
    if not path.is_file():raise ValueError("fixture source missing "+rel)
    return path
def make_fixture(src,root):
    root.mkdir()
    put(root,"fixture-note.txt",b"SYNTHETIC EGG ID; original body used only as test geometry")
    put(root,"version.dat",b"5670\n")
    def read(rel):return ordinary(src,rel).read_bytes()
    rel="ini/EudemonType.ini";row=unique(read(rel).splitlines(),lambda x:x.startswith(b"100110\t"))
    f=row.split(b"\t");assert f[77]==b"6101360" and f[79:81]==[b"400",b"400"]
    f[0]=SID;f[1]=NAME;put(root,rel,b"\t".join(f)+b"\r\n")
    rel="ini/SynPetEgg.ini";lines=read(rel).splitlines();i=lines.index(b"[Main]")
    row=unique(lines[i+1:],lambda x:x.startswith(b"100110\t"));f=row.split(b"\t");assert f[-1]==b"10100110"
    f[0]=SID;f[-1]=EGG;put(root,rel,b"\r\n".join(lines[:i+1]+[b"\t".join(f)])+b"\r\n")
    rel="ini/BuyEggType.ini";row=unique(read(rel).splitlines(),lambda x:len(x.split())==3 and x.split()[1]==b"10100110")
    f=row.split();f[0]=NAME;f[1]=EGG;put(root,rel,b" ".join(f)+b"\r\n")
    rel="ini/monstertype.ini";row=unique(read(rel).splitlines(),lambda x:len(x.split())==7 and x.split()[0]==b"10033")
    f=row.split();assert f[2]==b"100110";f[0]=MONSTER;f[1]=NAME;f[2]=SID;put(root,rel,b" ".join(f)+b"\r\n")
    rel="ini/sdb_tsv/ItemType.tsv";lines=read(rel).splitlines();head=lines[0].decode("utf-8-sig").split("\t");name_idx=head.index("szName");id_idx=head.index("uID")
    row=unique(lines[1:],lambda x:x.split(b"\t")[id_idx]==b"10100110")
    f=row.split(b"\t");f[id_idx]=EGG;f[name_idx]=NAME+"蛋".encode()
    put(root,rel,lines[0]+b"\r\n"+b"\t".join(f)+b"\r\n")
    rel="ini/sdb_tsv/MagicType.tsv";lines=read(rel).splitlines();head=lines[0].decode("utf-8-sig").split("\t")
    o=head.index("idType");l=head.index("uLevel")
    row=unique(lines[1:],lambda x:x.split(b"\t")[o]==b"6101360" and x.split(b"\t")[l]==b"1")
    put(root,rel,lines[0]+b"\r\n"+row+b"\r\n")
    # No fabricated animation files. Copy the exact existing look-400 geometry into
    # the isolated synthetic root; this tests the full reader and seven checks.
    for n in ["1.c3","1.dds","100.c3","110.c3","120.c3","401.c3","320.c3","330.c3","520.c3"]:
        rel="c3/monster/400/"+n;put(root,rel,ordinary(src,rel).read_bytes())

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("--asset-root",required=True,type=Path);ap.add_argument("--godot",default=os.environ.get("GODOT","godot"));a=ap.parse_args()
    src=a.asset_root.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="kx-egg-auto-") as t:
        t=Path(t);fixture=t/"source";make_fixture(src,fixture);home=t/"home";home.mkdir()
        env=dict(os.environ,HOME=str(home),XDG_DATA_HOME=str(home/"data"),XDG_CONFIG_HOME=str(home/"config"),XDG_CACHE_HOME=str(home/"cache"),GODOT_SILENCE_ROOT_WARNING="1")
        r=subprocess.run([a.godot,"--headless","--audio-driver","Dummy","--path",str(P),"--script","res://tests/egg_auto_policy.gd","--",str(src),str(fixture)],env=env,timeout=180)
        return r.returncode
if __name__=="__main__":raise SystemExit(main())
