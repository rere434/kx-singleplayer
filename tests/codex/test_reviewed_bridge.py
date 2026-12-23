"""Run the independently reviewed bridge against supplied real 5670 fixtures.
Use --asset-root and --source (the actual official workbook/ZIP). Writes only
to a fresh isolated temporary directory. No client files or saves touched.
"""
import argparse
import pathlib
import sys
import tempfile
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[2]/"tools"))
from review_pet_bridge import review, FILES
from check_battle_slots import load
from import_codex import read_sources, discover, build

def reject(func):
    try:func()
    except ValueError:return
    raise AssertionError("expected fail-closed")
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--asset-root",type=pathlib.Path,required=True)
    parser.add_argument("--source",type=pathlib.Path,required=True)
    args=parser.parse_args()
    a,c=args.asset_root.resolve(),args.source.resolve()
    tabs,*_=read_sources(discover([c]))
    loc,proof,result=review(a,tabs)
    assert not result["writes"] and set(loc)=={15}
    with tempfile.TemporaryDirectory(prefix="kx-reviewed-") as tmp:
        root=pathlib.Path(tmp)/"original_copy"
        out=pathlib.Path(tmp)/"codex"
        built=build([c],out,a,reviewed=True)
        assert built["linked"]==1 and built["pet_count"]==124
        baseline=(out/"catalog.json").read_bytes()
        for rel,limit in FILES.items():
            f=root/rel;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(load(a,rel,limit))
        assert review(root,tabs)[2]["differences"]==result["differences"]
        f=root/"ini/SynPetEgg.ini";prior=f.read_bytes();f.write_bytes(prior.replace(b"10100700",b"10100701"))
        reject(lambda:build([c],out,root,reviewed=True))
        assert (out/"catalog.json").read_bytes()==baseline
        f.write_bytes(prior)
        f=root/"data/eudemonface/00442.dds";prior=f.read_bytes();f.write_bytes(prior[:-1]+bytes([prior[-1]^1]));reject(lambda:review(root,tabs));f.write_bytes(prior)
        p=pathlib.Path(tmp)/"bridge.tsv";p.write_text("official_codex_pid\tsource_ref\n15\tfixture\n",encoding="utf-8")
        reject(lambda:build([c],out,root,p,reviewed=True))
        assert (out/"catalog.json").read_bytes()==baseline
    print("REVIEWED_IMPORT_GUARDS PASS: actual source, changed egg, portrait, explicit conflict, preserved index")
if __name__=="__main__":main()
