extends SceneTree
## Actual original source tables, actual WAV, and independent controlled receipts.
## It does not create learned skills or play an invented battle.
const C=preload("res://fx/immortal_ally_compound_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const A=preload("res://app/arena.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var routes={};var refs={};var facts={};var looks={};var snap={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("ALLY_IMMORTAL_COMPOUND_FAIL ",msg)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(90,80)
func fixture(id:String,grade:int,mode:String)->Array:
	looks={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_443","pet2":"monster_400","pet3":"monster_101","enemy1":"monster_480"}
	var units=[]
	for key in looks:
		var u={"id":key,"side":"enemy" if key=="enemy1" else "ally","source_appearance":looks[key],"hp":1200,"school_support_status":{}}
		if key=="hero1":u.merge({"god_rank":16,"max_god_power":1800,"god_power":1400})
		units.append(u)
	snap={"units":units}
	var w=C.profile(id,grade,mode);var picks=["hero1","hero2","pet1","pet2","pet3"].slice(0,int(w.cap))
	var cast={"kind":"cast","skill":id,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"target":picks[0],"target_body":looks[picks[0]],"rank":grade,"learned_immortal":true,"source_visual_beats":1,"amount":w.mp,"gp_cost":w.gp,"gp_before":1400,"gp_after":1400-int(w.gp),"source_mode":mode,"source_route":routes[id+":"+str(grade)],"immortal_compound_targets":picks,"target_count":picks.size()}
	var e=[cast]
	for pick in picks:
		e.append({"kind":"buff","skill":id,"stat":C.SCOPE[id],"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_mode":mode,"target":pick,"target_seat":pick,"target_body":looks[pick],"rank":grade,"attempt_rank":grade,"refreshed":true,"amount":3,"percent":w.percent,"compound_stats":w.stats,"source_status_group":"NULL","source_event_group":"NULL"})
	return e
func plan(e:Array)->Dictionary:return C.plan(snap,looks,e,0,point,point)
func wrong(e:Array,index:int,key:String,value)->bool:
	var q=e.duplicate(true);q[index][key]=value;return plan(q).is_empty()
func state(e:Dictionary,turns:int)->Dictionary:
	return {"skill":e.skill,"scope":e.stat,"rank":e.rank,"turns":turns,"percent":e.percent,"compound_stats":e.compound_stats,"source_id":e.source_id,"source_body":e.source_body,"source_appearance":e.source_appearance,"source_mode":e.source_mode,"target_body":e.target_body,"target_seat":e.target,"status_group":"NULL","tick_group":"NULL"}
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	var source=a[0];routes=N.routes_from_source(source,C.NAMES);refs=S.graded_status_refs(source)
	ck(routes.has("200114:89") and C.profile("200114",89,"actual_5670").is_empty(),"separate source extra89 not admitted")
	ck(C.profile("200113",1,"actual_5670").mp==144 and C.profile("200113",1,"actual_5670").gp==1000 and C.profile("200113",1,"historical_guide").mp==121 and C.profile("200113",1,"historical_guide").gp==500,"two distinct verified first-rank cost modes")
	ck(C.profile("200114",1,"actual_5670").mp==121 and C.profile("200114",1,"historical_guide").mp==72,"separate other first MP conflict")
	ck(C.profile("200114",12,"actual_5670").percent==23 and C.profile("200114",12,"historical_guide").percent==25,"different source description vs historical late grade")
	for id in C.NAMES:
		for grade in range(1,13):
			var key=id+":"+str(grade)
			ck(C.original(id,routes.get(key,{})),"actual exact source motions/audio and NULL graphics "+key)
			ck(refs.get(key,{}).get("null_state",false) and not refs[key].has("event") and S.requires_exact_grade(id),"actual original NULL status, not absent "+key)
			ck(C.profile(id,grade,"strict").is_empty(),"strict mode locked from source conflict "+key)
			for mode in ["actual_5670","historical_guide"]:
				var label=key+" "+mode;var e=fixture(id,grade,mode);var p=plan(e)
				ck(not p.is_empty() and p.labels.size()==e[0].target_count and p.pulses[0].contacts.size()==e[0].target_count and p.pulses[0].contacts[0].id=="hero1","true ally list includes selected own body; single compound result "+label)
				ck(not plan(JSON.parse_string(JSON.stringify(e))).is_empty(),"JSON semantic integer equality "+label)
				ck(p.motions==[{"code":902,"at":0.},{"code":612,"at":0.}] and is_equal_approx(float(p.first_impact),1.8),"raw exact original timing "+label)
				ck(wrong(e,0,"gp_cost",501) and wrong(e,0,"gp_after",0) and wrong(e,0,"amount",0) and wrong(e,0,"source_visual_beats",2),"actual MP/GP balances required "+label)
				ck(wrong(e,0,"source_mode","strict") and wrong(e,1,"source_mode","strict") and wrong(e,1,"source_body","player_0003"),"wrong mode/body refused "+label)
				ck(wrong(e,1,"source_status_group","buff507") and wrong(e,1,"source_event_group","fake") and wrong(e,1,"compound_stats",{"only_one":3}),"no invented state group or second event "+label)
				ck(wrong(e,1,"stat","damage_pct") and wrong(e,1,"target_seat","enemy1") and wrong(e,1,"percent",-C.profile(id,grade,mode).percent),"actual positive exact two fields and seat "+label)
				var q=e.duplicate(true);q.append(q[-1]);ck(plan(q).is_empty(),"repeated buff denied "+label)
				q=e.duplicate(true);q[1].kind="damage";ck(plan(q).is_empty(),"no actual HP attack in compound buff "+label)
				q=e.duplicate(true);q[0].immortal_compound_targets[1]="enemy1";q[2].target="enemy1";q[2].target_body=looks.enemy1;ck(plan(q).is_empty(),"enemy cannot borrow ally spell "+label)
				var st=state(e[1],2);snap.units[0].school_support_status[id]=st
				ck(S.lasting_states(snap.units[0]).get(id)==2 and S.state_rank(snap.units[0],id)==grade,"real state duration/rank recognized with original NULL media "+label)
				snap.units[0].school_support_status[id].source_mode="strict"
				ck(not S.lasting_states(snap.units[0]).has(id),"unknown mode cannot become original status "+label)
			if grade==7:ck(C.profile(id,grade,"actual_5670").cap==5 and C.profile(id,grade,"historical_guide").cap==4,"source mode VII original description conflict retained")
		var actual=fixture(id,1,"actual_5670");var old=fixture(id,12,"historical_guide")[1];actual=fixture(id,1,"actual_5670")
		snap.units[0].school_support_status[id]=state(old,2)
		actual[1].rank=12;actual[1].source_mode="historical_guide";actual[1].refreshed=false;actual[1].amount=2;actual[1].percent=old.percent;actual[1].compound_stats=old.compound_stats
		var p=plan(actual)
		ck(not p.is_empty() and 1 not in p.fresh and p.pulses[0].contacts.size()==actual[0].target_count-1,"retained prior real mode/rank does not re-hit "+id)
		snap.units[0].school_support_status.clear();ck(plan(actual).is_empty(),"fake retained old mode rejected "+id)
		actual=fixture(id,1,"actual_5670")
		var post_gp=int(actual[0].gp_after)
		actual.append({"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":looks.hero1,"god_rank":16,"max_god_power":1800,"gp_before":post_gp,"gp_after":post_gp+30,"amount":30})
		ck(C.gain_label(snap,looks,actual,actual.size()-1)=="神力 +30","real GP recovery after specific mode's actual cost "+id)
	var fx=FX.new();root.add_child(fx);ck(fx.setup(source,a[1]),"actual external source cache")
	N.install(fx,source,C.NAMES);fx.audio.watch_retirement()
	for id in C.NAMES:
		var e=fixture(id,12,"actual_5670");var p=plan(e);var cues=[]
		var cb=func(s,phase,code):cues.append([s,phase,code])
		fx.action_cue.connect(cb);var old=[fx.issued_fx,fx.issued_sounds]
		ck(fx.play_skill(id,point("hero1"),point("hero1"),12,p.pulses),"actual source spell media accepted "+id)
		ck(fx.issued_sounds==old[1]+1 and fx.audio.last_ref.to_lower()=="sound/tskill-magic.wav","only one actual original sound "+id)
		ck(cues==[[id,"intone",902],[id,"attack",612]],"only original initial action cues "+id)
		fx._process(1.79);ck(cues.size()==2,"native hit not early "+id)
		fx._process(.02);ck(cues==[[id,"intone",902],[id,"attack",612],[id,"hit",320]],"only one original hit for all true linked allies "+id)
		ck(fx.issued_fx==old[0],"original NULL phase art and state: no fabricated caster/target light "+id)
		facts[id]={"source_cues":cues,"one_real_sound":true,"actual_original_null":true}
		fx.action_cue.disconnect(cb);fx.retire_turn_fx()
	var audio_refs=fx.audio.retirement_probes();audio_refs.append_array(fx.audio._streams.values().map(func(v):return weakref(v)));fx.audio.shutdown();fx.free()
	var t0=Time.get_ticks_msec()
	while audio_refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t0<3000:await process_frame
	ck(not audio_refs.any(func(w):return w.get_ref()!=null),"original audio playback retired")
	print("ALLY_IMMORTAL_COMPOUND_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"facts":facts,"scope":"actual original source and mode-controlled receipts, not earned combat"}))
	quit(0 if errors.is_empty() else 1)
