import importlib.util, json, tempfile, unittest
from pathlib import Path
P=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("kx_tune",P/"tools/tune_rules.py")
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
class Rules(unittest.TestCase):
    def test_native_action_sound(self):
        group=mod.groups()["native_action_sound"]
        self.assertEqual(mod.make(group,["require_complete_variants=true","body_reactions=false"]),{"require_complete_variants":True,"body_reactions":False})
        for val in ["enabled=0","body_reactions=1","require_complete_variants=3","music_enabled=true"]:
            with self.subTest(val=val),self.assertRaises(ValueError):mod.make(group,[val])
    def test_interaction_policy_ui_only(self):
        g=mod.groups()["interaction_policy"]
        self.assertEqual(g["fields"]["thresholds.silver"]["default"],5000)
        self.assertEqual(g["fields"]["thresholds.spirit"]["default"],500)
        self.assertEqual(mod.make(g,["thresholds.silver=0","confirm_ordinary=true"]),{"thresholds":{"silver":0},"confirm_ordinary":True})
        self.assertEqual(mod.make(g,["thresholds.spirit=1000000000"]),{"thresholds":{"spirit":1000000000}})
        for key in ("thresholds.silver=-1","thresholds.spirit=1000000001","thresholds.silver=1.5","thresholds.spirit=true","confirm_ordinary=1","price=1"):
            with self.subTest(key=key),self.assertRaises(ValueError):mod.make(g,[key])
        with tempfile.TemporaryDirectory() as tmp:
            result=mod.main(["export","--section","interaction_policy","--set","thresholds.spirit=700","--out-dir",tmp])
            target=Path(tmp)/"interaction_policy.local.json"
            self.assertEqual(json.loads(target.read_text(encoding="utf-8")),result["overlay"])
            with self.assertRaises(OSError):mod.main(["export","--section","interaction_policy","--set","thresholds.spirit=0","--out-dir",tmp])
    def test_school_accuracy_fraction(self):
        r=mod.main(["preview","--section","school_accuracy","--set","hit_scale=0.75"])
        self.assertEqual(r["overlay"],{"hit_scale":0.75})
        for bad in ("-0.01","5.01","true"):
            with self.assertRaises(ValueError):
                mod.make(mod.groups()["school_accuracy"],["hit_scale="+bad])
    def test_achievement_potion_and_boss(self):
        self.assertEqual(mod.main(["preview","--section","person_achievements","--set","reward_milli_per_ball=500"])["overlay"], {"reward_milli_per_ball":500})
        self.assertEqual(mod.main(["preview","--section","double_experience_potion","--set","apply_yuan=false","--set","bonus_pct=50"])["overlay"], {"apply_yuan":False,"bonus_pct":50})
        boss = mod.main(["preview","--section","local_world_boss","--set","boss_stats.hp=2000","--set","chance_bp=500"])["overlay"]
        self.assertEqual(boss,{"chance_bp":500,"boss_stats":{"hp":2000,"mp":200,"atk":195,"def":115,"spd":108}})
        for sec, arg in [("person_achievements","reward_milli_per_ball=0"),("double_experience_potion","bonus_pct=401"),("local_world_boss","chance_bp=10001"),("local_world_boss","boss_stats.def=0")]:
            with self.assertRaises(ValueError):
                mod.make(mod.groups()[sec],[arg])
    def test_new_character_opening_selection(self):
        f=mod.groups()["creation"]["fields"]["opening.default"]
        self.assertEqual((f["default"],f["choices"]),("adventure",["adventure","experience"]))
        r=mod.main(["preview","--section","creation","--set","opening.default=experience"])
        self.assertEqual((r["file"],r["overlay"]),("role_creation.local.json",{"opening":{"default":"experience"}}))
        with self.assertRaises(ValueError):
            mod.main(["preview","--section","creation","--set","opening.default=sandbox"])
    def test_bamboo_trial(self):
        g=mod.groups()["bamboo_trial"]
        self.assertEqual(len(g["fields"]),26)
        self.assertEqual(g["fields"]["stages.grove.wood_guard_percent"]["default"],35)
        r=mod.main(["preview","--section","bamboo_trial","--set","min_wins=5","--set","stages.grove.enemy1.hp=3500","--set","stages.grove.wood_guard_percent=0"])
        self.assertEqual(r["file"],"bamboo_trial.local.json")
        self.assertEqual(r["overlay"],{"min_wins":5,"stages":{"grove":{"enemy1":{"hp":3500},"wood_guard_percent":0}}})
        for bad in ("min_wins=0","min_wins=true","stages.grove.wood_guard_percent=81","stages.grove.enemy1.spd=2001","stages.grove.percent=74","rewards.first_xp=2001","rewards.first_item=3","stages.grove.enemy1.type=12345"):
            with self.subTest(bad=bad),self.assertRaises(ValueError):mod.make(g,[bad])
    def test_defaults(self):
        v=mod.groups()
        self.assertGreater(len(v["battle"]["fields"]),30)
        self.assertEqual(v["battle"]["fields"]["fusion_rate"]["default"],.75)
        self.assertIn("用户确认",v["battle"]["fields"]["fusion_rate"]["source"])
        self.assertEqual(v["hunt"]["fields"]["fish_stats.hp"]["default"],360)
    def test_crystal_contract_policy(self):
        result=mod.main(["preview","--section","crystal_hunt","--set","crystals_per_victory=2","--set","enemy_stats.hp=425"])
        self.assertEqual(result["overlay"],{"crystals_per_victory":2,"enemy_stats":{"hp":425}})
        for field in ("crystals_per_victory=6","enemy_stats.hp=0","fish_stats.hp=360"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","crystal_hunt","--set",field])
    def test_local_initial_star_weights(self):
        g=mod.groups()["local_initial_star"]
        listed=mod.main(["list","--section","local_initial_star"])["sections"]["local_initial_star"]
        self.assertEqual((listed["file"],len(listed["fields"]),listed["fields"]["power"]["default"]),("local_star.local.json",6,3))
        self.assertEqual((listed["sum_bounds"][0]["min"],listed["sum_bounds"][0]["max"]),(1000,150000))
        partial=mod.main(["preview","--section","local_initial_star","--set","power=2","--set","weights.hp=6000"])
        self.assertEqual(partial["overlay"],{"power":2,"weights":{"hp":6000}})
        fields=["hp","mp","atk","def","agi"]
        def settings(vals):return [f"weights.{k}={v}" for k,v in zip(fields,vals)]
        self.assertEqual(mod.make(g,settings([1000,0,0,0,0]))["weights"]["hp"],1000)
        self.assertEqual(sum(mod.make(g,settings([30000]*5))["weights"].values()),150000)
        for bad in (settings([0]*5),settings([999,0,0,0,0]),["power=true"],["power=4"],["weights.hp=30001"],["weights.hp=1.5"],["weights.luck=1"]):
            with self.subTest(bad=bad),self.assertRaises(ValueError):mod.make(g,bad)
        with tempfile.TemporaryDirectory() as tmp:
            args=["export","--section","local_initial_star","--out-dir",tmp]
            with self.assertRaises(ValueError):mod.main(args+[v for a in settings([999,0,0,0,0]) for v in ("--set",a)])
            self.assertEqual(list(Path(tmp).iterdir()),[])
            result=mod.main(args+["--set","weights.hp=6000","--set","power=2"])
            path=Path(tmp)/"local_star.local.json"
            self.assertEqual(json.loads(path.read_text(encoding="utf-8")),result["overlay"])
            with self.assertRaises(OSError):mod.main(args+["--set","power=1"])
    def test_pet_birth(self):
        r=mod.main(["preview","--section","pet_birth","--set","rate_weight_percent.luck=0","--set","combat_per_point.mp=2"])
        self.assertEqual(r['file'],'pet_birth.local.json')
        self.assertEqual(r['overlay'],{'rate_weight_percent':{'luck':0},'combat_per_point':{'mp':2}})
        for bad in ('rate_weight_percent.agi=105','combat_per_point.hp=-1','combat_per_point.luck=1','fusion_rate=75'):
            with self.assertRaises(ValueError):mod.main(["preview","--section","pet_birth","--set",bad])
    def test_field_difficulty_only(self):
        r=mod.main(["preview","--section","ordinary_field","--set","maps.hou-pk01.stat_percent=130"])
        self.assertEqual(r["overlay"],{"maps":{"hou-pk01":{"stat_percent":130}}})
        for x in ("maps.bamboo.stat_percent=151","maps.bamboo.stat_percent=true","maps.bamboo.gold=2","maps.else.stat_percent=100"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","ordinary_field","--set",x])
    def test_grocery_price(self):
        self.assertEqual(mod.main(["preview","--section","grocery","--set","local_price_percent=2"])["overlay"],{"local_price_percent":2})
        for val in ("0","201","0.1","true"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","grocery","--set","local_price_percent="+val])
    def test_growth_profiles(self):
        r=mod.main(["preview","--section","hero_growth","--set","fixed_points_per_level=2","--set","growth_divisor=1200"])
        self.assertEqual(r["file"],"hero_training.local.json")
        self.assertEqual(r["overlay"],{"fixed_points_per_level":2,"growth_divisor":1200})
        for s in ("growth_variant=2","growth_divisor=0","fixed_points_per_level=-1","free_resets_per_day=true"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","hero_growth","--set",s])
    def test_partial_fees_expand(self):
        self.assertEqual(mod.main(["preview","--section","school","--set","fees.200022=5"])["overlay"],{"fees":{"200022":5,"200005":20}})
    def test_martial_shape(self):
        out=mod.main(["preview","--section","martial","--set","fees.100701=15","--set","life_basis=maximum"])["overlay"]
        self.assertEqual(out,{"fees":{"100001":12,"100701":15,"600008":14,"600005":24},"life_basis":"maximum"})
        for x in ("life_basis=all","fatigue_extra_pct=100.5","fees.100701=true","fees.100701=-1"):
            with self.assertRaises(ValueError):mod.make(mod.groups()["martial"],[x])
    def test_new_trainer_and_cover(self):
        v=mod.main(["preview","--section","three_schools","--set","fees.501001=0"])
        self.assertEqual(v['overlay'],{'fees':{'300005':14,'400028':12,'501001':0}})
        self.assertEqual(mod.main(["preview","--section","native_guard","--set","share_percent=35","--set","scope=basic_only"])['overlay'],{"share_percent":35,"scope":"basic_only"})
        for x in ("share_percent=120","share_percent=-1","scope=every_hit","pet_guard=two_pets","share_percent=true"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","native_guard","--set",x])
    def test_pet_relief_and_penglai(self):
        for key in ("manual","auto_on_ko","consume_owner_turn"):
            self.assertEqual(mod.main(["preview","--section","pet_relief","--set",key+"=false"])["overlay"], {key:False})
        arr=mod.main(["preview","--section","penglai_upper","--set","pricing.200022=[19,2]"])["overlay"]["pricing"]
        self.assertEqual(arr,{"200022":[19,2],"200005":[52,16]})
        for pair in ("[1]","[true,1]","[1,3,8]","[1,-1]","[0,100001]","19","[1.5,2]"):
            with self.assertRaises(ValueError):mod.make(mod.groups()["penglai_upper"],["pricing.200005="+pair])
    def test_capture_fieldlog_and_martial_ranks(self):
        self.assertEqual(mod.main(["preview","--section","ordinary_capture","--set","base_bp=0","--set","injury_bonus_bp=10000"])["overlay"],{"base_bp":0,"injury_bonus_bp":10000})
        self.assertEqual(mod.main(["preview","--section","fieldlog","--set","hero_xp=85"])["overlay"],{"hero_xp":85})
        self.assertEqual(mod.main(["preview","--section","martial_ranks","--set","pricing.600005=[3,5]"])["overlay"]["pricing"],{"600005":[3,5],"100001":[18,9],"100701":[25,12],"600008":[22,11]})
        for g,x in [("ordinary_capture","base_bp=10001"),("ordinary_capture","allow.bamboo=1"),("martial_ranks","pricing.600008=[2,-3]"),("fieldlog","hero_xp=0")]:
            with self.assertRaises(ValueError): mod.make(mod.groups()[g],[x])
    def test_trio_rank_price(self):
        data=mod.main(["preview","--section","trio_ranks","--set","pricing.300005=[7,8]"])
        self.assertEqual(data["overlay"],{"pricing":{"300005":[7,8],"400028":[20,10]}})
        self.assertEqual(data["file"],"trio_ranks.local.json")
        for spec in ["pricing.300005=[0,-1]","pricing.501001=[2,6]","enabled=3"]:
            with self.assertRaises(ValueError):mod.make(mod.groups()["trio_ranks"],[spec])
    def test_hatch_parameters(self):
        cfg=mod.main(["preview","--section","egg_hatch","--set","price_silver=31","--set","seconds=20","--set","base.mp=120"])
        self.assertEqual(cfg["file"],"egg_hatch.local.json")
        self.assertEqual(cfg["overlay"]["base"],{"hp":630,"mp":120,"atk":80,"def":55,"agi":65})
        self.assertEqual((cfg["overlay"]["price_silver"],cfg["overlay"]["seconds"]),(31,20))
        for x in ("seconds=0","base.mp=401","loyalty=1","price_silver=true","species=100110"):
            with self.assertRaises(ValueError):mod.make(mod.groups()["egg_hatch"],[x])
    def test_egg_whitelist_and_stroll(self):
        g=mod.groups()
        for mode in ["auto_verified","allowlist"]:
            self.assertEqual(mod.make(g["egg_hatch"],["admission="+mode]),{"admission":mode})
        with self.assertRaises(ValueError):mod.make(g["egg_hatch"],["admission=accept_any"] )
        for ids in [[],["200110","401800"]]:
            self.assertEqual(mod.make(g["egg_hatch"],["allowed_species="+json.dumps(ids)]),{"allowed_species":ids})
        for ids in [["01"],["１１１"],[0],["1","1"],["123456789"],[str(x) for x in range(129)]]:
            with self.assertRaises(ValueError):mod.make(g["egg_hatch"],["allowed_species="+json.dumps(ids)])
        self.assertEqual(mod.make(g["pet_stroll"],["follow_distance=64","enabled=false"]),{"follow_distance":64,"enabled":False})
        for bad in ("follow_distance=121","height=0","height=true","hp=12"):
            with self.assertRaises(ValueError):mod.make(g["pet_stroll"],[bad])
    def test_local_patrol_trigger(self):
        g=mod.groups()["local_patrol"]
        self.assertEqual(mod.make(g,["maps.bamboo.walk_steps=11"]),{"maps":{"bamboo":{"walk_steps":11}}})
        for x in ("maps.5topure05-01.walk_steps=0","maps.bamboo.walk_steps=61","maps.bamboo.domain=1","enabled=true"):
            with self.assertRaises(ValueError):mod.make(g,[x])
    def test_ordinary_resale(self):
        g=mod.groups()["ordinary_resale"]
        self.assertEqual(mod.make(g,["return_percent=42"]),{"return_percent":42})
        for x in ("return_percent=100","return_percent=0","return_percent=1.5","return_percent=true","give_gold=6"):
            with self.assertRaises(ValueError):mod.make(g,[x])
    def test_ordinary_forge(self):
        v=mod.main(["preview","--section","equipment_forge","--set","fee_percent=13","--set","enabled=false"])
        self.assertEqual(v["overlay"],{"fee_percent":13,"enabled":False})
        self.assertEqual(v["file"],"equipment_forge.local.json")
        for x in ("fee_percent=101","fee_percent=0","fee_percent=true","gold=600"):
            with self.assertRaises(ValueError):mod.make(mod.groups()["equipment_forge"],[x])
    def test_validate(self):
        g=mod.groups()
        for k,vs in [("music",["gain_db=1"]),("music",["gain_db=NaN"]),("music",["enabled=1"]),("hunt",["scales_per_victory=0"]),("hunt",["fish_stats.hp=true"]),("hunt",["entry_policy=unlock_all"]),("battle",["hp_wave_min=900001"]),("battle",["hp_wave_min=600","hp_wave_max=400"]),("battle",["fusion_rate=0.7","fusion_rate=0.9"]),("alchemy",["new=1"])]:
            with self.subTest(k=k,vs=vs),self.assertRaises(ValueError):mod.make(g[k],vs)
    def test_native_traits_roundtrip(self):
        out=mod.main(["preview","--section","native_traits","--set","splash_damage_percent=65"])
        self.assertEqual(out["overlay"],{"splash_damage_percent":65})
        for v in ("201","-1","true","0.2"):
            with self.assertRaises(ValueError):mod.main(["preview","--section","native_traits","--set","splash_damage_percent="+v])
    def test_no_existing_file_touched(self):
        with tempfile.TemporaryDirectory() as tmp:
            args=["export","--section","hunt","--set","scales_per_victory=4","--out-dir",tmp]
            self.assertEqual(mod.main(args)["overlay"],{"scales_per_victory":4});p=next(Path(tmp).iterdir());before=p.read_bytes()
            with self.assertRaises(OSError):mod.main(args)
            self.assertEqual(p.read_bytes(),before)
    def test_reject_unknown(self):
        with self.assertRaises(ValueError):mod.main(["list","--section","secret"])
        with self.assertRaises(ValueError):mod.main(["preview","--section","music"])
if __name__=="__main__":unittest.main()
