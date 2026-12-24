extends SceneTree
## Controlled schema fixtures, exact actual source. Not a learned gameplay receipt.
const D=preload("res://fx/immortal_demon_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const A=preload("res://app/arena.gd")
var n=0;var errors=[];var source_routes={};var refs={};var snap={};var looks={"hero1":"player_0001"}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("DEMON_RECEIPT_FAIL ",msg)
func _initialize():run.call_deferred()
func fixture(grade:int,mode:String)->Array:
	var u={"id":"hero1","side":"ally","source_appearance":looks.hero1,"source_type":"hero","hp":1500,"mp":300,"god_rank":11 if mode=="historical_guide" else 18,"max_god_power":1400,"god_power":900,"atk":500,"spd":300,"school_support_status":{}}
	snap={"units":[u],"yuanying":{"active":"hero"}}
	var proof={"skill":D.ID,"active_skill":D.ID,"rank":grade,"source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_pet_key":"","source_pet_uid":"","target_id":"hero1","target_seat":"hero1","target_body":looks.hero1,"target_pet_key":"","target_pet_uid":"","source_mode":mode,"scope":"attack_agility_pct","compound_stats":D.stats(grade),"percent":D.stats(grade).atk_pct,"turns":D.duration(mode,grade),"status_group":D.STATE,"tick_group":"NULL","learned_immortal":true,"source_visual_beats":1,"rounding":"nearest"}
	var c=proof.duplicate(true)
	c.merge({"kind":"cast","actor":"hero1","target":"hero1","amount":200,"mp_cost":200,"mp_before":300,"mp_after":100,"gp_cost":500,"gp_before":900,"gp_after":400,"source_route":source_routes[D.ID+":"+str(grade)],"immortal_demon_targets":["hero1"],"target_count":1,"source_status_group":D.STATE,"source_event_group":"NULL"})
	var b=proof.duplicate(true)
	b.merge({"kind":"buff","actor":"hero1","target":"hero1","stat":"attack_agility_pct","attempt_rank":grade,"refreshed":true,"amount":proof.turns,"source_status_group":D.STATE,"source_event_group":"NULL","before_atk":500,"after_atk":500+roundi(500.*float(proof.compound_stats.atk_pct)/100.),"before_spd":300,"after_spd":300+roundi(300.*float(proof.compound_stats.spd_pct)/100.)})
	return [c,b]
func plan(e:Array)->Dictionary:return D.plan(snap,looks,e,0)
func wrong(e:Array,i:int,k:String,v)->bool:
	var q=e.duplicate(true);q[i][k]=v
	return plan(q).is_empty()
func record(b:Dictionary,remaining:int)->Dictionary:
	var st={}
	for k in ["skill","active_skill","rank","source_mode","scope","status_group","tick_group","source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_id","target_seat","target_body","target_pet_key","target_pet_uid","learned_immortal","source_visual_beats","rounding","compound_stats","percent"]:st[k]=b[k]
	st.turns=remaining;return st
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	source_routes=N.routes_from_source(args[0],D.NAMES);refs=S.graded_status_refs(args[0])
	ck(D.duration("strict",1)==0 and D.duration("strict",12)==0,"strict locked, no accepted state")
	ck(not D.original(89,source_routes[D.ID+":89"]),"extra89 not ordinary")
	for g in range(1,13):
		var r=refs.get(D.ID+":"+str(g),{})
		ck(r.get("state")=={"name":D.STATE,"field":"strStatusEffect","anchor":"target"} and not r.has("event") and S.requires_exact_grade(D.ID),"exact original persistent state/NULL event rank%d"%g)
		for mode in D.MODES:
			var label="%s/%d"%[mode,g];var e=fixture(g,mode);var p=plan(e)
			ck(not p.is_empty() and p.get("state_rank")==g and p.get("mode")==mode and p.get("fresh") and p.get("motions")==[{"code":401,"at":0.}] and p.get("pulses")==[{"contacts":[]}],"one true self buff, original 401 no own hit: "+label)
			ck(not D.plan(JSON.parse_string(JSON.stringify(snap)),looks,JSON.parse_string(JSON.stringify(e)),0).is_empty(),"semantic JSON numeric equivalence "+label)
			ck(wrong(e,0,"source_mode","strict") and wrong(e,1,"source_mode","strict") and wrong(e,0,"rank",89),"reject locked/wrong mode and extra row "+label)
			ck(wrong(e,0,"target","hero2") and wrong(e,0,"target_count",2) and wrong(e,0,"immortal_demon_targets",["hero1","hero2"]) and wrong(e,0,"target_body","player_0002"),"only actual caster body "+label)
			ck(wrong(e,0,"mp_cost",199) and wrong(e,0,"mp_before",301) and wrong(e,0,"mp_after",101) and wrong(e,0,"gp_cost",499) and wrong(e,0,"gp_after",401),"actual MP/GP debit "+label)
			ck(wrong(e,1,"source_body","player_0002") and wrong(e,1,"source_pet_uid","other") and wrong(e,1,"target_pet_key","other") and wrong(e,1,"attempt_rank",89),"exact rank/body identity "+label)
			ck(wrong(e,1,"source_status_group","card_appear") and wrong(e,1,"source_event_group","CardShow03") and wrong(e,1,"compound_stats",{"atk_pct":g*2+3,"dodge_pct":g+4}),"no Card10047 invented dodge or group "+label)
			ck(wrong(e,1,"before_atk",499) and wrong(e,1,"before_spd",299) and wrong(e,1,"after_atk",0) and wrong(e,1,"stat","dodge_pct"),"actual pre-action attributes, no false state "+label)
			var q=e.duplicate(true);q.append(q[1].duplicate(true));ck(plan(q).is_empty(),"duplicate buff rejected "+label)
			q=e.duplicate(true);q[1].kind="damage";ck(plan(q).is_empty(),"no fabricated own HP damage "+label)
			snap.units[0].god_rank=10 if mode=="historical_guide" else 17
			ck(plan(e).is_empty(),"actual qualification gate "+label)
			snap.units[0].god_rank=11 if mode=="historical_guide" else 18;snap.yuanying.active="yuan"
			ck(plan(e).is_empty(),"no active Yuan body substitute "+label)
			snap.yuanying.active="hero"
			snap.units[0].school_support_status[D.ID]=record(e[1],1)
			ck(S.lasting_states(snap.units[0]).get(D.ID)==1 and S.state_rank(snap.units[0],D.ID)==g and S.support_status(snap.units[0]).has("天魔1"),"actual old duration and exact grade state "+label)
			snap.units[0].school_support_status[D.ID].source_body="wrong"
			ck(not S.lasting_states(snap.units[0]).has(D.ID),"foreign old body cannot borrow status "+label)
	var prior=fixture(1,"historical_guide")[1];var actual=fixture(12,"actual_5670");var old=record(prior,1);snap.units[0].school_support_status[D.ID]=old
	var retained=actual[1].duplicate(true);retained.merge(old,true);retained.merge({"refreshed":false,"attempt_rank":12,"amount":1,"after_atk":500,"after_spd":300},true);actual[1]=retained
	var p=plan(actual);ck(not p.is_empty() and not p.fresh and p.state_rank==1 and p.mode=="historical_guide" and p.label.contains("保留旧状态"),"actual retained state does not restart new rank group")
	snap.units[0].school_support_status.clear();ck(plan(actual).is_empty(),"unproven retained old state rejected")
	actual=fixture(12,"actual_5670")
	actual.append({"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":looks.hero1,"god_rank":18,"max_god_power":1400,"gp_before":400,"gp_after":430,"amount":30})
	ck(D.gain_label(snap,looks,actual,2)=="神力 +30","only actual postcost recovery label")
	actual[2].gp_before=900;ck(D.gain_label(snap,looks,actual,2)=="","no fictional recovery")
	print("DEMON_RECEIPT_CONTROLLED ",JSON.stringify({"checks":n,"errors":errors,"scope":"36 explicit-mode rank fixture combinations and actual original status rows; no actual learned gameplay claimed"}))
	quit(0 if errors.is_empty() else 1)
