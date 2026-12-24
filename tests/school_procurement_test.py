#!/usr/bin/env python3
"""Synthetic authored metadata only; no original task metadata stored in this fixture."""
import tempfile,sys,unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(P/"tools"))
import school_procurement as p
class Procurement(unittest.TestCase):
    def setUp(self):
        self.home=tempfile.TemporaryDirectory(prefix="kx-school-procurement-fixture-");self.root=Path(self.home.name)
        for path in ["ini","ini_明文","ini/sdb_tsv","map/map"]:(self.root/path).mkdir(parents=True)
        def put(path,txt): (self.root/path).write_text(txt,encoding="utf-8")
        self.put=put
        put("ini/GameMap.dat","[100]\nFile=map/map/school.dmap\n[200]\nFile=map/map/market.dmap\n")
        put("ini/MapFlagNPC.ini","[500]\nMapID=100\nPos=3,4\nTips=FixtureSchool\n")
        put("ini/NpcID.dat","[500]\nNickname=FixtureSchool\n")
        put("ini/shop.dat","[Shop1]\nID=700\nName=货郎\nType=1\nItemAmount=3\nItem0=901\nItem1=902\nItem2=903\n")
        put("ini/sdb_tsv/ItemType.tsv","\t".join(("uID","szName","strTypeDesc",*p.PRICES))+"\n"+"".join(f"{i}\t{n}\t任务物品\t{price}\t"+"\t".join(["0"]*7)+"\n" for i,n,price in [(901,"FixtureToken",100),(902,"FixtureSecond",200),(903,"FixtureFree",0)]))
        # Placeholder begin and original root with second unresolved command.
        base="Type=41\nCanAccept=1\nRank=1\nAuto=2\nFirst=1\nmap=0\nSex=0\nprofession=[11]\nLv_min=0\nLv_max=300\nprequest=1\nPrize=Unproved original reward\nIntentionDesp=Fixture\nSynopsis=Fixture\n"
        root="[quest_id:9100]\n"+base+"Name=师门日常\nBeginNpcID=[FixtureSchool 500 100 3 4]\nFinishNpcID=[xxx 0 0 0 0]\nIntentAmount=2\nIntention0=与[npc FixtureSchool 500 100 3 4]对话[chk_quest 4979 0 1 1]\nIntention1=[opaque_fixture 1]\nContent=Fixture school entry\n"
        def delivery(id,item,name,place="FixtureVillage"):
            return f"[quest_id:{id}]\n"+base+f"Name=Fixture {id}\nBeginNpcID=[xxx 0 0 0 0]\nFinishNpcID=[FixtureSchool 500 100 3 4]\nIntentAmount=1\nIntention0=将{name}带给[npc FixtureSchool 500 100 3 4][chk_item 1 {item} 1]\nContent=前往{place}的货郎购买{name}\n"
        self.text=root+delivery(9101,901,"FixtureToken")+delivery(9102,902,"FixtureSecond")+delivery(9103,901,"FixtureToken","DifferentVillage")+delivery(9104,903,"FixtureFree")
        witness="[quest_id:9201]\nType=102\nName=Fixture original purchase\nIntention0=找FixtureVillage[npc 货郎 700 200 007 008]购买FixtureToken[chk_item 1 901 1]\n"
        self.witness=witness
        (self.root/"ini/Questinfo.dat").write_bytes(b"fake protected bytes\0")
        put("ini_明文/Questinfo.dat",self.text)
        put("ini/QuestInfo2.dat",witness)
        # Map presence is never real terrain evidence.
        put("map/map/market.dmap","fixture not a native map")
    def tearDown(self):self.home.cleanup()
    def audit(self):return p.audit(p.Source(self.root))
    def test_overlay_candidate_and_unknown_rewards(self):
        d=self.audit();self.assertFalse(d["runtime_admitted"]);self.assertFalse(d["local_rewards"]["enabled"])
        self.assertEqual(d["source_files"]["ini/Questinfo.dat"]["path"],"ini_明文/Questinfo.dat")
        self.assertEqual(d["summary"]["exact_waypoint_candidates"],2)
        a,b,c,e=d["records"];self.assertEqual(a["vendor"]["evidence_kind"],"exact_same_sku_purchase")
        self.assertEqual(b["vendor"]["evidence_kind"],"same_unique_vendor_shelf_and_place")
        self.assertEqual(a["assignment_entry_candidates"][0]["other_objectives_inert"],{"intention1":"[opaque_fixture 1]"})
        self.assertEqual(a["vendor"]["point"]["cell"],[7,8]);self.assertEqual(a["vendor"]["point"]["terrain"],"unprobed")
        self.assertIn("original_physical_map_missing_or_unproved",a["gaps"])
        self.assertIn("task_text_does_not_bind_same_place_item",c["gaps"])
        self.assertIn("item_type_name_or_ordinary_price_unproved",e["gaps"])
        self.assertTrue(all(not x["runtime_admitted"] for x in d["records"]))
    def test_conflicting_vendor_location(self):
        self.put("ini/QuestInfo2.dat",self.witness+"[quest_id:9300]\nBeginNpcID=[货郎 700 200 42 31]\n")
        d=self.audit();self.assertEqual(d["summary"].get("exact_waypoint_candidates",0),0)
        self.assertIn("vendor_coordinate_unproved_or_conflicting",d["records"][0]["gaps"])
        self.assertEqual(len(d["records"][0]["vendor"]["positions"]),2)
    def test_duplicate_task_and_shelf(self):
        self.put("ini/QuestInfo2.dat",self.witness+"[quest_id:9101]\nType=41\n")
        d=self.audit();self.assertIn("unknown_task_fields_or_assignment",d["records"][0]["gaps"])
        self.put("ini/shop.dat",(self.root/"ini/shop.dat").read_text()+"[Shop2]\nID=701\nName=货郎\nType=1\nItemAmount=1\nItem0=901\n")
        d=self.audit();self.assertIn("ordinary_shelf_not_unique",d["records"][0]["gaps"])
    def test_no_silent_overlay_fallback(self):
        self.put("ini_明文/QUESTINFO.DAT",self.text) if not sys.platform.startswith("win") else None
        if not sys.platform.startswith("win"):
            with self.assertRaises(ValueError):self.audit()
if __name__=="__main__":unittest.main()
