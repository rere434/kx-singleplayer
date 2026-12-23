#!/usr/bin/env python3
"""Authored source metadata cases only. No original task or files bundled."""
import importlib.util,json, tempfile, unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("coverage",P/"tools/quest_coverage.py");coverage=importlib.util.module_from_spec(spec);spec.loader.exec_module(coverage)
class CoverageTest(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(prefix="kx-coverage-test-");self.root=Path(self.temp.name)
        for x in ["ini/sdb_tsv","map/map"]:(self.root/x).mkdir(parents=True)
        self.put("ini/GameMap.dat","[101]\nFile=map/map/a.dmap\n[102]\nFile=map/map/b.dmap\n[103]\nFile=map/map/a.dmap\n")
        self.put("ini/MapFlagNPC.ini","[10]\nMapID=101\nPos=1,2\nTips=A\n[11]\nMapID=102\nPos=3,4\nTips=B\n")
        self.put("map/map/a.dmap","not a real DMAP, proof disabled")
        self.put("ini/sdb_tsv/ItemType.tsv","uID\tszName\tstrTypeDesc\n9\tTest\t任务物品\n")
    def tearDown(self):self.temp.cleanup()
    def put(self,path,text): (self.root/path).write_text(text,encoding="utf8")
    def row(self,id,start="[A 10 101 1 2]",end="[B 11 102 3 4]",pre="0"):
        return f"[quest_id:{id}]\nType=31\nName=Authored {id}\nBeginNpcID={start}\nFinishNpcID={end}\nprequest={pre}\nIntention0=将Test带给[npc B 11 102 3 4][chk_item 1 9 1]\nIntention1=前往[map Unknown 102 6 7][mystery 8]\nUseItem=7\nUnknownFlag=do not interpret\nLv_min=1\nLv_max=100\nPrize=经验:1 元婴经验:0\n"
    def test_all_rows_and_gaps(self):
        self.put("ini/Questinfo.dat",self.row("900")+self.row("901","[xxx 0 0 0 0]",pre="900"))
        self.put("ini/QuestInfo2.dat",self.row("900")+self.row("902","[A 10 103 1 2]",pre="899"))
        r=coverage.audit(coverage.Loose(self.root))
        self.assertEqual((r["rows"],r["unique_ids"],r["duplicate_ids"]),(4,3,["900"]))
        self.assertEqual(r["logical_domains_with_dmap"],{"101":"a","103":"a"})
        self.assertEqual(r["physical_dmaps_with_mapping"],["a"])
        self.assertEqual(r["terrain_probe"]["mode"],"not_requested")
        sample=r["records"][0]
        self.assertTrue(sample["start"]["physical_exists"])
        self.assertEqual(sample["start"]["terrain"],"unprobed")
        self.assertTrue(sample["start"]["npc_flag_match"])
        self.assertFalse(sample["end"]["physical_exists"])
        self.assertTrue(sample["end"]["npc_flag_match"])
        self.assertIn("ambiguous_source",sample["gaps"])
        self.assertIn("end_missing_original_map",sample["gaps"])
        self.assertIn("start_terrain_or_reachability_unproved",sample["gaps"])
        self.assertEqual(sample["item_references"]["9"]["name"],"Test")
        self.assertIsNone(sample["item_references"]["7"])
        self.assertEqual(sample["other_source_fields"]["unknownflag"],"do not interpret")
        self.assertIn("opaque_not_executed",{x["kind"] for x in sample["tokens"]})
        self.assertEqual(sample["implementation"],"unimplemented")
        self.assertIn("901",sample["successors"])
        alias=r["records"][3]
        self.assertFalse(alias["start"]["npc_flag_match"])
        self.assertIn("original_predecessor_source_absent",alias["gaps"])
    def test_ambiguous_and_symlink_refuse(self):
        outside=self.root/"outside";outside.mkdir()
        (outside/"x").write_bytes(b"x")
        (self.root/"ini/link").symlink_to(outside,target_is_directory=True)
        self.assertIsNone(coverage.Loose(self.root).locate("ini/link/x"))
        self.put("ini/Questinfo.dat","a")
        self.put("ini/QUESTINFO.DAT","b")
        self.assertIsNone(coverage.Loose(self.root).locate("ini/Questinfo.dat"))
    def test_safe_csv_and_placeholders(self):
        self.assertEqual(coverage.plain("=SUM(1,2)"),"'=SUM(1,2)")
        self.assertFalse(coverage.endpoint("[xxx 0 0 0 0]")["valid"])
        self.assertEqual(coverage.physical("map/map/../a.dmap"),"")
if __name__=="__main__":unittest.main()
