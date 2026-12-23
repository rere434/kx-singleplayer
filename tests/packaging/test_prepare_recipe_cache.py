"""Synthetic cache lifecycle tests. The mocked child supplies only a test WebP header;
this verifies actual Prepare/cache publication/validation, not original effect rendering."""
import hashlib,json,os,sys,tempfile
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"tools"))
import import_assets
import prepare_local as prep

def put(p,b):
    p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b);return p

def same_metadata_edit(p,b):
    before=p.stat();assert len(b)==before.st_size
    p.write_bytes(b);os.utime(p,ns=(before.st_atime_ns,before.st_mtime_ns))
    assert p.stat().st_size==before.st_size and p.stat().st_mtime_ns==before.st_mtime_ns

def main():
    checks=[]
    def ok(v,name):
        assert v,name;checks.append(name)
    with tempfile.TemporaryDirectory(prefix="kx-fx-recipe-") as t:
        d=Path(t);root=d/"原始输入";root.mkdir();idx=d/"catalog";cache=d/"cache"
        action=put(root/"ini/Action3DEffect.ini",b"0146.0401.000.999=test_group1\n")
        magic=put(root/"ini/sdb_tsv/MagicType.tsv",b"idType\tuAtkDelay\n1\t1000\n")
        sound=put(root/"ini/ActionSound.ini",b"0146.999.0401=sound/test1\n")
        model=put(root/"c3/effect/test_group1/1.c3",b"fixture only")
        def catalogue(force=False):
            summary=import_assets.scan(root,idx,force)
            assert summary["ok"]
            return prep.js(idx/"catalog.json")
        def sig(c):return prep.fingerprint(c,None,[])
        def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
        c1=catalogue();s1=sig(c1)
        ok(c1["entries"]["ini/Action3DEffect.ini"]["sha256"]==digest(action),"ordinary directory index already records the action table")
        warm=catalogue()
        ok(sig(warm)==s1 and warm["cache"]["scanned"]==2 and warm["cache"]["reused"]==2,"warm scan refreshes only two recipe files, not all assets")
        same_metadata_edit(action,b"0146.0401.000.999=test_group2\n")
        c2=catalogue();s2=sig(c2)
        ok(c2["entries"]["ini/Action3DEffect.ini"]["sha256"]==digest(action) and s2!=s1,"same-size same-mtime action recipe changed")
        same_metadata_edit(magic,b"idType\tuAtkDelay\n1\t1001\n")
        c3=catalogue();s3=sig(c3)
        ok(s3!=s2 and c3["entries"]["ini/sdb_tsv/MagicType.tsv"]["sha256"]==digest(magic),"same-size same-mtime magic timing changed")
        same_metadata_edit(sound,b"0146.999.0401=sound/test2\n")
        ok(sig(catalogue())==s3,"runtime-only ActionSound does not invalidate atlas recipe")
        # Existing asset IO policy remains incremental; force-index can handle a timestamp-preserving binary edit.
        same_metadata_edit(model,b"fixture edit")
        oldhash=c3["entries"]["c3/effect/test_group1/1.c3"]["sha256"]
        ok(catalogue()["entries"]["c3/effect/test_group1/1.c3"]["sha256"]==oldhash,"large effect inputs retain existing warm metadata policy")
        force=catalogue(True)
        ok(sig(force)!=s3 and force["entries"]["c3/effect/test_group1/1.c3"]["sha256"]==digest(model),"force-index still catches preserved-metadata asset edit")
        # Optional table addition/deletion and case variation affect the signature.
        action.unlink()
        c4=catalogue()
        ok(prep.recipe_catalog(c4)["ini/action3deffect.ini"] is None and sig(c4)!=sig(force),"optional recipe deletion invalidates")
        action=put(root/"ini/Action3DEffect.ini",b"0146.0401.000.999=test_group2\n")
        c5=catalogue()
        ok(sig(c5)!=sig(c4),"optional recipe addition invalidates")
        renamed=action.with_name("action3deffect.ini")
        action.rename(renamed);c6=catalogue()
        ok(prep.recipe_catalog(c6)==prep.live_recipes(root),"case-variant table stays visible and uniquely resolved")
        if os.name!="nt":
            duplicate=put(root/"ini/Action3DEffect.ini",b"0146.0401.000.999=ambiguous\n")
            try:prep.recipe_catalog(catalogue())
            except ValueError:ok(True,"duplicate casefold recipe refused")
            else:ok(False,"duplicate casefold recipe refused")
            duplicate.unlink()
            target=renamed.with_name("unrelated.ini");renamed.rename(target);renamed.symlink_to(target.name)
            try:prep.live_recipes(root)
            except ValueError:ok(True,"recipe link refused")
            else:ok(False,"recipe link refused")
            renamed.unlink();target.rename(renamed)
        status=put(root/"ini/sdb_tsv/SkillStatus.tsv",b"dwSkillID\tstrStatusEffect\n40000101\tbuff_542\n")
        c7=catalogue()
        ok(prep.recipe_catalog(c7)["ini/sdb_tsv/skillstatus.tsv"][1]==digest(status) and sig(c7)!=sig(c6),"independent status recipe added")
        same_metadata_edit(status,b"dwSkillID\tstrStatusEffect\n40000101\tbuff_543\n")
        c8=catalogue()
        ok(sig(c8)!=sig(c7) and c8["entries"]["ini/sdb_tsv/SkillStatus.tsv"]["sha256"]==digest(status),"same-size same-mtime status recipe change invalidates")
        status.unlink()
        ok(prep.recipe_catalog(catalogue())["ini/sdb_tsv/skillstatus.tsv"] is None,"optional status recipe deletion detected")
        flight=put(root/"ini/flyeffect.ini",b"[2]\nAmount=1\nfixture_fly_a 0 50 0 0 1002 Abdication 0 50\n")
        cf=catalogue()
        ok(prep.recipe_catalog(cf)["ini/flyeffect.ini"][1]==digest(flight),"actual flight recipe presence and hash")
        same_metadata_edit(flight,b"[2]\nAmount=1\nfixture_fly_b 0 50 0 0 1002 Abdication 0 50\n")
        cf2=catalogue()
        ok(sig(cf2)!=sig(cf) and cf2["entries"]["ini/flyeffect.ini"]["sha256"]==digest(flight),"same-size same-mtime flight source change invalidates")
        flight.unlink()
        ok(prep.recipe_catalog(catalogue())["ini/flyeffect.ini"] is None,"optional flight recipe deletion detected")
        arr=put(root/"ini/BattleArray.ini",b"[10000101]\nEffect1=first1\nEffect2=hold1\nEffect3=last1\n")
        ca=catalogue()
        ok(prep.recipe_catalog(ca)["ini/battlearray.ini"][1]==digest(arr),"actual independent array recipe hashed")
        same_metadata_edit(arr,b"[10000101]\nEffect1=first2\nEffect2=hold1\nEffect3=last1\n")
        ca2=catalogue()
        ok(sig(ca2)!=sig(ca),"same-metadata independent array edit invalidates")
        arr.unlink()
        ok(prep.recipe_catalog(catalogue())["ini/battlearray.ini"] is None,"optional array source removal detected")
        # Real bake/publish function with a stub child that emits a tiny test-only header.
        child_calls=[];mutate=[False]
        def fake_child(cmd,**kwargs):
            child_calls.append(1);stage=Path(cmd[cmd.index("--cache")+1])
            blob=b"RIFF\x10\x00\x00\x00WEBPTEST fixture"
            put(stage/"atlases/a.webp",blob)
            manifest={"version":1,"routes":{"1:1":{}},"groups":{"test":{"src":"atlases/a.webp"}}}
            put(stage/"effects.json",json.dumps(manifest).encode())
            if mutate[0]:
                same_metadata_edit(renamed,b"0146.0401.000.999=test_group4\n")
            return SimpleNamespace(returncode=0)
        def once():
            c=catalogue();recipes=prep.recipe_catalog(c)
            return prep.bake(root,None,cache,sig(c),[],True,recipes)[0]
        with patch.object(prep.subprocess,"run",side_effect=fake_child),patch.object(prep.importlib.util,"find_spec",return_value=True):
            ok(once()=="prepared" and len(child_calls)==1,"cold cache published")
            prior=(cache/"prepare_receipt.json").read_bytes()
            ok(once()=="reused_verified" and len(child_calls)==1 and (cache/"prepare_receipt.json").read_bytes()==prior,"unchanged full cache reuses verified bytes without a child process")
            same_metadata_edit(renamed,b"0146.0401.000.999=test_group3\n")
            ok(once()=="prepared" and len(child_calls)==2 and once()=="reused_verified" and len(child_calls)==2,"recipe edit triggers one rebuild, then reuse")
            old_mark=(cache/"prepare_receipt.json").read_bytes();old_manifest=(cache/"effects.json").read_bytes()
            same_metadata_edit(magic,b"idType\tuAtkDelay\n1\t1002\n");mutate[0]=True
            try:once()
            except ValueError:ok((cache/"prepare_receipt.json").read_bytes()==old_mark and (cache/"effects.json").read_bytes()==old_manifest and not (cache/".prepare.lock").exists(),"recipe changes during baking: prior manifest/receipt remain byte-identical and lock released")
            else:ok(False,"reject recipe changes during baking")
    print(json.dumps({"passed":len(checks),"cases":checks,"media":"synthetic stub only"},ensure_ascii=False))
if __name__=="__main__":main()
