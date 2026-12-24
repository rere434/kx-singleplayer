"""Only invented textual fixtures; never require or distribute real game tables."""
import sys
import unittest
import tempfile
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from audit_direct_egg_prices import catalog,ITEM
from check_battle_slots import load

class TestEggAudit(unittest.TestCase):
    def setUp(self):
        self.name="假想测试宠"; self.sid="876543"; self.egg="90801234"
        t=["0"]*81;t[:2]=[self.sid,self.name];t[2:4]=["1","2"];t[79:81]=["321","321"]
        self.data=[f"{self.name} {self.egg} 3\n",f"{self.sid}\t1\t150\t{self.egg}\n",
            "\t".join(ITEM)+"\n"+"\t".join([self.egg,self.name+"蛋","宠物蛋","3","0","0","0"])+"\n","\t".join(t),
            "[Face321]\nFrameAmount=4\nFrame0=data/EudemonFace/00321.dds\n"]
    def run_one(self, d=None,face=lambda _:True):return catalog(*(d or self.data),face)["rows"][0]
    def test_positive_and_non_related_ids(self): self.assertTrue(self.run_one()["source_candidate"])
    def test_no_inferred_link_at_all(self):
        d=self.data.copy();d[1]="";r=self.run_one(d)
        self.assertFalse(r["source_candidate"]);self.assertIsNone(r["type_id"])
    def test_zero_not_free(self):
        d=self.data.copy();d[0]=d[0].replace(" 3"," 0");d[2]=d[2].replace("\t3\t","\t0\t")
        r=self.run_one(d);self.assertIn("both_zero_price",r["reasons"]);self.assertFalse(r["source_candidate"])
    def test_price_disagreement(self):
        d=self.data.copy();d[0]=d[0].replace(" 3"," 8");r=self.run_one(d)
        self.assertEqual((8,3), (r["listed_price"],r["item_price"]));self.assertFalse(r["source_candidate"])
    def test_duplicate_or_bad_rows(self):
        for ix in [0,1,3,4]:
            d=self.data.copy();d[ix]+="\n"+d[ix];self.assertFalse(self.run_one(d)["source_candidate"],ix)
        d=self.data.copy();d[2]+=d[2].splitlines()[-1]+"\n";self.assertFalse(self.run_one(d)["source_candidate"])
    def test_zero_placeholder(self):
        d=self.data.copy();d[3]=d[3].replace("\t1\t2\t","\t0\t0\t")
        self.assertIn("invalid_or_placeholder_initial_ranges",self.run_one(d)["reasons"])
    def test_ambiguous_species(self):
        d=self.data.copy();d[1]+=d[1].replace(self.egg,"90801235")
        self.assertEqual(self.run_one(d)["explicit_bridge"],"ambiguous")
    def test_no_portrait_fallback(self):
        self.assertFalse(self.run_one(face=lambda _:False)["source_candidate"])
        d=self.data.copy();d[4]=d[4].replace("EudemonFace","../out")
        self.assertIn("portrait_path_missing_or_ambiguous",self.run_one(d)["reasons"])
    def test_non_egg_and_extra_charge(self):
        d=self.data.copy();d[2]=d[2].replace("宠物蛋","任务物品").replace("\t3\t0\t","\t3\t10\t")
        r=self.run_one(d);self.assertIn("item_name_or_class_differs",r["reasons"]);self.assertIn("nonzero_other_price_or_action",r["reasons"])
    def test_logical_plain_config_overlay(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            (root/'ini').mkdir();(root/'ini_明文').mkdir()
            raw=root/'ini/BuyEggType.ini';raw.write_bytes(b'raw\x00')
            clear=root/'ini_明文/BuyEggType.ini';clear.write_bytes(self.data[0].encode())
            self.assertEqual(load(root,'ini/BuyEggType.ini',4096),self.data[0].encode())
            self.assertEqual(raw.read_bytes(),b'raw\x00')
            clear.unlink();self.assertEqual(load(root,'ini/BuyEggType.ini',4096),b'raw\x00')
            clear.mkdir()
            with self.assertRaises(ValueError):load(root,'ini/BuyEggType.ini',4096)
    def test_fail_closed_headers(self):
        d=self.data.copy();d[2]=d[2].replace("uPrice","uID",1)
        with self.assertRaises(ValueError):self.run_one(d)
if __name__=="__main__":unittest.main()
