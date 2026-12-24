"""Original composite source parser safety tests; named fixtures are not original art."""
import sys,unittest,tempfile,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"tools"))
from native_effect_lists import parse,expand,load,prepare,finalize,texture_only_dirs
from fx_group_cache import source_record

class OriginalComposition(unittest.TestCase):
    def test_order_and_relative_delays(self):
        defs=parse("[ROOT]\nAmount=2\nLeaf_X 100\nNested 300\n[nested]\nAmount=2\nLeaf_Y 0\nLeaf_Z 1000")
        self.assertEqual(expand(defs,"root"),[
            {"group":"leaf_x","delay_ms":100},{"group":"leaf_y","delay_ms":300},{"group":"leaf_z","delay_ms":1300}])
    def test_reject_bad_source_combinations(self):
        bad=[
            "[A]\nAmount=1\nB 0\n[B]\nAmount=1\nA 0",
            "[A]\nAmount=1\nA 0",
            "[A]\nAmount=2\nC 0\nc 1",
            "[A]\nAmount=2\nC 0\nB 0\n[B]\nAmount=1\nC 0",
            "[A]\nAmount=1\nC 0\n[a]\nAmount=1\nD 0",
            "[A]\nAmount=2\nC 0",
            "[A]\nAmount=1\nC -1",
            "[A]\nAmount=1\n../C 0",
            "[A]\nAmount=1\nC 1.5",
            "[A]\nAmount=1\nC 0000",
            "[A]\nAmount=1\nC 60001",
            "[A]\nAmount=1\nB 60000\n[B]\nAmount=1\nC 1",
            "[A]\nAmount=0",
            "[A]\nAmount=1\n秘密 0",
            "[A]\nAmount=1\nC 0\nC 1",
        ]
        for v in bad:
            with self.subTest(v=v),self.assertRaises(ValueError):parse(v)
    def test_selection_and_conflict(self):
        d={"definitions":parse("[A]\nAmount=1\nB 5\n[B]\nAmount=1\nC 1\n[D]\nAmount=1\nE 20")}
        p,wanted=prepare(d,{"a","x"},{})
        self.assertEqual(wanted,{"c","x"})
        self.assertEqual(p["a"]["leaves"],[{"group":"c","delay_ms":6}])
        self.assertEqual(set(p),{"a"})
        p,wanted=prepare(d,{"a"},{"b":[(0,Path("/fixture/b"))]})
        self.assertEqual(p["a"]["status"],"ambiguous_direct_and_composite_source")
        self.assertEqual(wanted,set())
        p,wanted=prepare(d,set(),{},True)
        self.assertEqual(set(p),{"a","b","d"})
        self.assertEqual(wanted,{"c","e"})
    def test_overlay_source_and_texture_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            for cfg,name in (("ini_明文","Leaf"),("ini","Other")):
                p=root/cfg/"3DEffectList.ini";p.parent.mkdir();p.write_text("[Parent]\nAmount=1\n"+name+" 0\n")
            m=load(root);self.assertTrue(m["actual_path"].startswith("ini_明文/"))
            self.assertEqual(expand(m["definitions"],"parent"),[{"group":"leaf","delay_ms":0}])
            d=root/"c3/effect/branch/Leaf";d.mkdir(parents=True);(d/"test.dds").write_bytes(b"synthetic marker, not decoded")
            self.assertEqual(texture_only_dirs([root/"c3/effect"],{"leaf"},{}),{"leaf":[[0,"branch/Leaf",1]]})
            self.assertEqual(texture_only_dirs([root/"c3/effect"],{"leaf"},{"leaf":[(0,d)]}),{})
            p=root/"ini_明文"/"3DEffectList.ini";p.write_text("[Parent]\nAmount=1\n../bad 0")
            self.assertEqual(load(root)["status"],"invalid_original_definition")
    def test_strict_child_proof(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);source=root/"src";folder=source/"magic"/"leaf";folder.mkdir(parents=True)
            (folder/"own.c3").write_bytes(b"synthetic metadata fixture");(folder/"own.dds").write_bytes(b"synthetic metadata fixture")
            stage=root/"stage";(stage/"atlases").mkdir(parents=True);atlas=stage/"atlases/leaf.webp";atlas.write_bytes(b"synthetic metadata fixture")
            m={"definitions":parse("[Parent]\nAmount=1\nleaf 0")}
            plans,_=prepare(m,{"parent"},{})
            files=source_record(source,folder)
            g={"leaf":{"status":"ready","src":"atlases/leaf.webp","extra":{}}}
            v=finalize(m,plans,g,{"leaf":(0,folder,files)},[source],True,stage)["children"]["leaf"]
            self.assertTrue(v["source_bound"])
            self.assertEqual(v["atlas_sha256"],hashlib.sha256(atlas.read_bytes()).hexdigest())
            self.assertEqual(v["source_files"],files)
            self.assertFalse(finalize(m,plans,g,{"leaf":(0,folder,files)},[source],False,stage)["children"]["leaf"]["source_bound"])
            self.assertFalse(finalize(m,plans,g,{"leaf":(1,folder,files)},[root,source],True,stage)["children"]["leaf"]["source_bound"])
            g["leaf"]["extra"]["inferMaterialLayers"]=["fake"]
            self.assertFalse(finalize(m,plans,g,{"leaf":(0,folder,files)},[source],True,stage)["children"]["leaf"]["source_bound"])
            g["leaf"].pop("src")
            self.assertFalse(finalize(m,plans,g,{},[source],True,stage)["children"]["leaf"]["source_bound"])

if __name__=="__main__":unittest.main()
