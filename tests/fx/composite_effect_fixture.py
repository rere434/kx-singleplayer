"""Run the original composite source negative check and authored C3/DDS
positive control against the actual local prep + Godot integration.
Fixtures are temporary, non-original, never game release assets.
"""
import argparse,os,sys,tempfile,subprocess,shutil,json
from pathlib import Path
from PIL import Image
BASE=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(BASE/"tests"))
from scene_prepare_test import build_group
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",required=True,type=Path)
    p.add_argument("--actual-cache",required=True,type=Path)
    p.add_argument("--godot",required=True,type=Path)
    p.add_argument("--prepare-project",type=Path,default=BASE)
    a=p.parse_args()
    with tempfile.TemporaryDirectory(prefix="kx-composite-fixture-") as d:
        b=Path(d);source=b/"source";cache=b/"cache";h=b/"home";h.mkdir()
        # Exact actual route table is used for grade/phase validation; only
        # the list and small source art below are authored controlled fixtures.
        sys.path.insert(0,str(a.prepare_project/"tools"))
        from plain_config import choose
        magic=choose(a.root,"ini/sdb_tsv/MagicType.tsv")
        if magic is None:raise ValueError("actual source MagicType required")
        cfg=source/"ini/sdb_tsv";cfg.mkdir(parents=True)
        shutil.copyfile(magic,cfg/"MagicType.tsv")
        (source/"ini/3deffectlist.ini").write_text(
            "[backtrack]\nAmount=3\nfixture_first 0\nfixture_late 400\nfixture_dds_only 500\n",encoding="ascii")
        build_group(source,"fixture_first");late=build_group(source,"fixture_late")
        Image.new("RGBA",(4,4),(200,30,110,200)).save(late/"1.dds")
        no=source/"c3/effect/scene/mine/fixture_dds_only";no.mkdir(parents=True)
        Image.new("RGBA",(4,4),(255,180,0,200)).save(no/"1.dds")
        cmd=[sys.executable,"-B",str(a.prepare_project/"tools/fx_prepare.py"),"--root",str(source),"--cache",str(cache),"--skills","500052","--portable"]
        prep=subprocess.run(cmd,check=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=180)
        print(prep.stdout)
        data=json.loads((cache/"effects.json").read_text())
        assert data["groups"]["fixture_first"]["src"] and data["groups"]["fixture_late"]["src"]
        assert data["groups"]["fixture_dds_only"]["status"]=="source_texture_only_no_c3"
        env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(h/"data"),XDG_CONFIG_HOME=str(h/"config"),XDG_CACHE_HOME=str(h/"cache"))
        return subprocess.run([str(a.godot),"--headless","--path",str(BASE),"-s",str(BASE/"tests/fx/composite_effect_lists.gd"),"--",str(a.root),str(a.actual_cache),str(source),str(cache)],env=env,timeout=180,check=False).returncode
if __name__=="__main__":raise SystemExit(main())
