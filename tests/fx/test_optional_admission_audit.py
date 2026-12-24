import json,os,sys,tempfile,unittest
from unittest.mock import patch
from types import SimpleNamespace
from pathlib import Path
HERE=Path(__file__).resolve().parents[2];sys.path.insert(0,str(HERE/"tools"))
from audit_fx_optional_admission import POLICIES,PASSIVE_TAIL,RAINBOW,DEMON,DEMON_MODES,LINGXIAO,DEW,HIDDEN_DEFEND,SCHEMA,diff_rows,output_guard,counts,run_policy

def row(passive=False,hash_="a"):
    return {"scope":"ordinary_school","passive":passive,"source_route_sha256":hash_}

class OptionalAdmissionAudit(unittest.TestCase):
    def test_exact_optional_delta(self):
        base={"rows":{"500011:1":row(True),"100001:1":row()}}
        for name,(_,expected) in POLICIES.items():
            opt={"rows":base["rows"]|{k:row(v) for k,v in expected.items()}}
            d=diff_rows(base,opt,expected)
            self.assertTrue(d["expected_difference_passed"],name)
            self.assertEqual(set(d["added"]),set(expected))
            self.assertEqual(d["counts"]["ranks"],len(base["rows"])+len(expected))
            self.assertEqual(base["rows"],{"500011:1":row(True),"100001:1":row()})
    def test_unexpected_change_or_removal_kept_not_verified(self):
        base={"rows":{"500011:1":row(True),"100001:1":row()}}
        opt={"rows":{"500011:1":row(True,"bad"),"500056:1":row()}}
        d=diff_rows(base,opt,RAINBOW)
        self.assertFalse(d["expected_difference_passed"])
        self.assertIn("100001:1",d["removed"]);self.assertIn("500011:1",d["changed"]);self.assertIn("500056:1",d["added"])
    def test_demon_explicit_modes_and_joint_policy(self):
        for mode in DEMON_MODES:
            o,e=POLICIES["demon-"+mode.replace("_","-")]
            self.assertEqual(o,{"immortal_demon.local.json":{"source_mode":mode}})
            self.assertEqual(e,{f"600004:{i}":False for i in range(1,13)})
            self.assertNotIn("600004:89",e)
        o,e=POLICIES["demon-actual-with-rainbow-client-star"]
        self.assertEqual(e,DEMON|RAINBOW|PASSIVE_TAIL)
        self.assertEqual(len(e),27)
        self.assertEqual(o["immortal_demon.local.json"],{"source_mode":"actual_5670"})
        self.assertFalse(any(k in o for k in ("rules.local.json","god_power.local.json")))
    def test_lingxiao_distinct_gate_and_joint(self):
        for mode in ("actual_5670","historical_guide"):
            o,e=POLICIES["lingxiao-"+mode.replace("_","-")]
            self.assertEqual(o,{"immortal_arrays.local.json":{"lingxiao_mode":mode}})
            self.assertEqual(e,{f"100023:{i}":False for i in range(1,13)})
            self.assertNotIn("100022:1",e)
        o,e=POLICIES["lingxiao-actual-with-demon-rainbow-client-star"]
        self.assertEqual(e,DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO)
        self.assertEqual(len(e),39)
        self.assertEqual(o["immortal_arrays.local.json"],{"lingxiao_mode":"actual_5670"})
    def test_dew_client_and_historical_rank_tail_only(self):
        for mode in ("client_table","historical_guide"):
            o,e=POLICIES["dew-"+mode.replace("_","-")]
            self.assertEqual(o,{"school_healing_ranks.local.json":{"dew_conflict_mode":mode}})
            self.assertEqual(e,{f"200083:{i}":False for i in range(6,13)})
            self.assertNotIn("200083:5",e)
        o,e=POLICIES["reviewed-client-modes-with-dew"]
        self.assertEqual(e,DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO|DEW)
        self.assertEqual(len(e),46)
        self.assertEqual(o["school_healing_ranks.local.json"],{"dew_conflict_mode":"client_table"})
    def test_hidden_defend_is_one_local_passive_only(self):
        o,e=POLICIES["hidden-defend-local-basic"]
        self.assertEqual(o,{"local_hidden_defend.local.json":{"mode":"local_basic_defend"}})
        self.assertEqual(e,{"400050:1":True})
        o,e=POLICIES["reviewed-client-modes-with-dew-and-hidden-defend"]
        self.assertEqual(e,DEMON|RAINBOW|PASSIVE_TAIL|LINGXIAO|DEW|HIDDEN_DEFEND)
        self.assertEqual(len(e),47)
        self.assertEqual(o["local_hidden_defend.local.json"],{"mode":"local_basic_defend"})
        self.assertNotIn("400035:1",e)
        self.assertFalse(diff_rows({"rows":{}},{"rows":{"400050:1":row(False)}},HIDDEN_DEFEND)["expected_difference_passed"])
    def test_no_passive_promotion_to_active(self):
        base={"rows":{}}
        d=diff_rows(base,{"rows":{k:row(False) for k in PASSIVE_TAIL}},PASSIVE_TAIL)
        self.assertFalse(d["expected_difference_passed"])
    def test_isolated_known_file_and_cleanup(self):
        selected=POLICIES["rainbow-with-client-star"][0]
        original_home=os.environ.get("HOME")
        proof=[]
        def fake_run(cmd,**kwargs):
            env=kwargs["env"];home=Path(env["HOME"])
            self.assertNotEqual(str(home),original_home)
            self.assertEqual(env["XDG_DATA_HOME"],str(home/"data"))
            self.assertEqual(env["XDG_CONFIG_HOME"],str(home/"config"))
            sub=home/"data"/"KXOfflineRPG"
            self.assertEqual({p.name for p in sub.iterdir()},set(selected))
            self.assertEqual({p.name:json.loads(p.read_text()) for p in sub.iterdir()},selected)
            self.assertIn("res://tests/native_school_visual_coverage.gd",cmd)
            proof.append(home)
            return SimpleNamespace(returncode=0,stdout="actual test stand-in")
        with patch("audit_fx_optional_admission.subprocess.run",side_effect=fake_run),patch("audit_fx_optional_admission.checked_snapshot",return_value={"rows":{}}):
            self.assertEqual(run_policy(Path("/fake/godot"),Path("/fake/project"),Path("/fake/asset"),"a"*40,selected),{"rows":{}})
        self.assertEqual(len(proof),1)
        self.assertFalse(proof[0].exists())
        self.assertEqual(os.environ.get("HOME"),original_home)
    def test_arbitrary_override_rejected_before_process(self):
        with patch("audit_fx_optional_admission.subprocess.run") as run:
            with self.assertRaises(ValueError):
                run_policy(Path("/fake/godot"),Path("/fake/project"),Path("/fake/asset"),"a"*40,{"../../config.json":{"enabled":True}})
            run.assert_not_called()
    def test_output_guard(self):
        with tempfile.TemporaryDirectory() as td:
            p=Path(td);root=p/"original";root.mkdir();project=p/"project";project.mkdir();baseline=p/"default.json";baseline.write_text("{}")
            out=p/"optional.json"
            self.assertEqual(output_guard(out,baseline,project,root),out)
            for bad in [baseline,p/"fx_admitted_rows.json",root/"output.json",project/"tools/fx_admitted_rows.json"]:
                with self.assertRaises(ValueError):output_guard(bad,baseline,project,root)
            out.write_text("{}")
            with self.assertRaises(ValueError):output_guard(out,baseline,project,root)
            out.write_text(json.dumps({"schema":SCHEMA,"scope":"audit-only-not-default"}))
            self.assertEqual(output_guard(out,baseline,project,root),out)
if __name__=="__main__":unittest.main(verbosity=2)
