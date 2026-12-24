#!/usr/bin/env python3
"""Authored table fixtures only, never original map or reward data."""
import tempfile,unittest,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import school_waypoint as w
class Waypoint(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(prefix="kx-school-waypoint-fixture-");self.r=Path(self.tmp.name)
        for d in ("ini","ini_明文","ini/sdb_tsv","map/map"):(self.r/d).mkdir(parents=True)
        self.put("ini/GameMap.dat","[100]\nFile=map/map/school.dmap\n[200]\nFile=map/map/target.dmap\n")
        self.put("ini/MapFlagNPC.ini","[500]\nMapID=100\nPos=3,4\nTips=FixtureSchool\n")
        self.put("map/map/target.dmap","authored file; NOT decoded terrain")
        self.base="Type=41\nCanAccept=1\nRank=1\nAuto=2\nFirst=1\nmap=0\nSex=0\nprofession=[11]\nLv_min=0\nLv_max=300\nprequest=1\nPrize=unknown formula\nIntentionDesp=Fixture\nSynopsis=Fixture\n"
        self.root="[quest_id:9100]\n"+self.base+"Name=师门日常\nBeginNpcID=[FixtureSchool 500 100 3 4]\nFinishNpcID=[xxx 0 0 0 0]\nIntentAmount=2\nIntention0=与[npc FixtureSchool 500 100 3 4]对话[chk_quest 4979 0 1 1]\nIntention1=[opaque_fixture 1]\nContent=Fixture\n"
        self.text=self.root+self.record("9101")
        (self.r/"ini/Questinfo.dat").write_bytes(b"not plaintext\0")
        self.put("ini_明文/Questinfo.dat",self.text)
        self.put("ini/QuestInfo2.dat","[quest_id:9201]\nName=authored other\n")
        fields=("uID","szName","strTypeDesc",*w.PRICES,*w.EXTRA)
        self.items="\t".join(fields)+"\n"+"\n".join("\t".join((sku,name,"任务物品",price,*(["0"]*7),action,"1","0")) for sku,name,price,action in (("901","空的聚灵瓶","1000","9200000"),("902","满的聚灵瓶","1000","0"),("903","满的聚灵瓶","0","0")))+"\n"
        self.put("ini/sdb_tsv/ItemType.tsv",self.items)
    def tearDown(self):self.tmp.cleanup()
    def put(self,rel,text): (self.r/rel).write_text(text,encoding="utf8")
    def record(self,id,inp="901",out="902",x="7"):
        return f"[quest_id:{id}]\n"+self.base+f"Name=Fixture {id}\nBeginNpcID=[xxx 0 0 0 0]\nFinishNpcID=[FixtureSchool 500 100 3 4]\nIntentAmount=1\nUseItem={inp}\nIntention0=前往[map FixturePoint 200 {x} 8]使用空的聚灵瓶，获得满的聚灵瓶[chk_item 1 {out} 1]\nContent=Fixture\n"
    def audit(self):return w.audit(w.Source(self.r))
    def test_exact_metadata_no_payment(self):
        d=self.audit();r=d["records"][0];self.assertEqual(d["summary"]["exact_exchange_candidates"],1)
        self.assertEqual(d["source_files"]["ini/Questinfo.dat"]["path"],"ini_明文/Questinfo.dat")
        self.assertFalse(d["runtime_admitted"]);self.assertFalse(d["local_rewards"]["enabled"])
        self.assertFalse(r["runtime_admitted"]);self.assertEqual(r["supply"],"assignment_server_unproved")
        self.assertEqual(r["point"]["cell"],[7,8]);self.assertEqual(r["point"]["terrain"],"unprobed")
        self.assertEqual(r["assignment_entry_candidates"][0]["other_objectives_inert"],{"intention1":"[opaque_fixture 1]"})
        self.assertEqual(d["source_price_pair_counts"],[{"input_raw_price":"1000","output_raw_price":"1000","rows":1}])
        self.assertIn("receiver_original_dmap_missing",r["gaps"])
        self.assertIn("original_assignment_supply_turnin_daily_reward_unproved",r["gaps"])
    def test_same_pair_conflicting_location(self):
        self.put("ini_明文/Questinfo.dat",self.text+self.record("9102",x="9"))
        d=self.audit();self.assertEqual(d["summary"].get("exact_exchange_candidates",0),0)
        self.assertTrue(all("pair_or_point_conflict" in r["gaps"] for r in d["records"]))
    def test_different_result_same_input(self):
        self.put("ini_明文/Questinfo.dat",self.text+self.record("9102",out="903"))
        d=self.audit();self.assertEqual(d["summary"].get("exact_exchange_candidates",0),0)
    def test_wrong_source_action_and_duplicate_id(self):
        self.put("ini/sdb_tsv/ItemType.tsv",self.items.replace("9200000","1"))
        d=self.audit();self.assertIn("source_item_type_name_action_or_count_unproved",d["records"][0]["gaps"])
        self.put("ini/sdb_tsv/ItemType.tsv",self.items)
        self.put("ini/QuestInfo2.dat","[quest_id:9101]\nType=41\n")
        self.assertIn("unreviewed_task_shape",self.audit()["records"][0]["gaps"])
    def test_unproved_start_or_receiver(self):
        self.put("ini_明文/Questinfo.dat",self.text.replace("BeginNpcID=[xxx 0 0 0 0]","BeginNpcID=[FixtureSchool 500 100 3 4]"))
        self.assertIn("unreviewed_task_shape",self.audit()["records"][0]["gaps"])
        self.put("ini_明文/Questinfo.dat",self.text)
        self.put("ini/MapFlagNPC.ini","[500]\nMapID=100\nPos=4,4\nTips=FixtureSchool\n")
        self.assertIn("receiver_flag_mismatch",self.audit()["records"][0]["gaps"])
if __name__=="__main__":unittest.main()
