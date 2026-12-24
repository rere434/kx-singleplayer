extends SceneTree
## Actual local source recipes and controlled receipt cases, not earned battle.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDs={"300067":"魔血化骨","300042":"血毒术","300072":"群魔袭"}
const GROUPS={"300067":"buff507","300042":"buff_542","300072":"eud_skill_sy_2"}
const LOOKS={"hero1":"player_0001","pet1":"monster_101","enemy1":"monster_400","enemy2":"monster_480","enemy3":"monster_469","hero2":"player_0003"}
var checks=0
var errors=[]
var snapshot={"units":[]}
var fx
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("SHURA_GRADED_MEDIA_FAIL ",label)
func point(_id:String)->Vector2:return Vector2(100,100)
func _initialize():run.call_deferred()
func make_cast(id:String,g:int,r:Dictionary,picks:Array)->Dictionary:
	var c={"kind":"cast","actor":"hero1","target":picks[0],"skill":id,"rank":g,"source_route":r,"source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"target_count":picks.size()}
	c["curse_targets" if id=="300067" else "poison_targets"]=picks
	if id=="300072":c.merge({"main_pet_id":"pet1","main_pet_key":"fixture-main","main_pet_uid":"fixture-uid","main_pet_appearance":LOOKS.pet1,"main_pet_stars":20,"assist_actor":"pet1"})
	return c
func result(id:String,g:int,k:String,dst:String)->Dictionary:
	var who="pet1" if id=="300072" else "hero1"
	var x={"kind":k,"skill":id,"actor":who,"target":dst,"rank":g,"source_id":who,"source_body":LOOKS[who],"source_appearance":LOOKS[who],"source_pet_key":"fixture-main" if who=="pet1" else "","source_pet_uid":"fixture-uid" if who=="pet1" else "","target_body":LOOKS[dst],"amount":150}
	if k=="debuff":
		x.merge({"stat":"incoming_damage" if id=="300067" else ("blood_poison" if id=="300042" else "group_injury"),"percent":20,"scope":"physical","amount":5,"damage_per_turn":20,"attempt_rank":g,"refreshed":true,"source_status_group":GROUPS[id],"source_event_group":"NULL"},true)
	elif k=="damage":x.phase="initial"
	return x
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var src=str(args[0]);var cache=str(args[1]);var rows=Native.routes_from_source(src,IDs)
	fx=FX.new();root.add_child(fx);fx.setup(src,cache);Native.install(fx,src,IDs)
	for key in LOOKS:
		var u={"id":key,"side":"ally" if key.begins_with("hero") or key.begins_with("pet") else "enemy","hp":100,"source_appearance":LOOKS[key]}
		if key=="pet1":u.merge({"source_pet_id":"fixture-main","assist_uid":"fixture-uid","assist_stars":20})
		snapshot.units.append(u)
	var status=Plan.graded_status_refs(src)
	ck(rows.keys().filter(func(k):return int(str(k).get_slice(":",1)) in range(1,13)).size()==36 and rows.keys().filter(func(k):return int(str(k).get_slice(":",1))>12).size()==11,"36 ordinary and 11 separate raw non-tree rows")
	for id in IDs:
		for g in range(1,13):
			var key=id+":"+str(g);var r=fx.describe(id,g)
			var n=mini(5,ceili(float(g)/2.));var suffix="" if n==1 else "_"+str(n)
			var names=["conjure-dnfg_5","xlskill_sc","xlskill_at","xlskill_be"] if id=="300072" else (["conjure-xiuluo"+suffix,"magic_300007_screen","magic_300007"] if id=="300067" else ["conjure-xiuluo"+suffix,"magic_300043"+suffix,"magic_300043"+suffix])
			var sounds={} if id=="300072" else {"attack":"sound/skill-mxhg.wav" if id=="300067" else "sound/skill-xds.wav"}
			ck(r==rows.get(key) and r.groups.map(func(x):return x.name)==names and r.sounds==sounds and int(r.actions.uAtkAction)==(642 if id=="300072" else 611) and int(r.actions.uAtkDelay)==(1800 if id=="300072" else 1000) and int(r.actions.uHitCount)==(2 if id=="300072" else 1) and int(r.actions.uHitInterval)==(1500 if id=="300072" else 500),"exact original source group/action/time "+key)
			ck(status.get(key,{}).get("state",{}).get("name")==GROUPS[id] and not status[key].has("event") and Plan.periodic_tick_ref(src,id,g).is_empty(),"exact source lasting and NULL periodic recipe "+key)
			ck(r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and not fx.groups.get(GROUPS[id],{}).has("src") and fx.missing_audio_refs(id,g).size()==sounds.size(),"current sample lacks original groups/audio "+key)
			var picks=["enemy2"] if id=="300042" else ["enemy2","enemy1"] if id=="300067" else ["enemy2","enemy1","enemy3"]
			var c=make_cast(id,g,r,picks)
			var events=[c];var expected={}
			for target in picks:
				if id!="300067":expected[events.size()]=3.3 if id=="300072" else 1.;events.append(result(id,g,"damage",target))
				expected[events.size()]=3.3 if id=="300072" else 1.;events.append(result(id,g,"debuff",target))
			var p=Plan.plan(events,0,r.actions,point,point,LOOKS,snapshot)
			ck(p.get("pulses",[]).size()==(2 if id=="300072" else 1) and p.pulses[0].contacts.map(func(x):return x.id)==picks and p.effect_time.size()==expected.size() and expected.keys().all(func(i):return is_equal_approx(float(p.effect_time.get(i,-1)),float(expected[i]))),"one actual result/receiver at original beat "+key)
			var invalid=events.duplicate(true)
			invalid[0]["curse_targets" if id=="300067" else "poison_targets"]=["enemy2","enemy2"];invalid[0].target_count=2
			ck(Plan.plan(invalid,0,r.actions,point,point,LOOKS,snapshot).is_empty(),"duplicate targets blocked "+key)
			invalid=events.duplicate(true);invalid[1].source_body="monster_other"
			p=Plan.plan(invalid,0,r.actions,point,point,LOOKS,snapshot)
			ck(not p.effect_time.has(1),"foreign source identity rejected "+key)
			invalid=events.duplicate(true);invalid[1].rank=1 if g!=1 else 2
			p=Plan.plan(invalid,0,r.actions,point,point,LOOKS,snapshot)
			ck(not p.effect_time.has(1),"foreign rank rejected "+key)
			var applied=result(id,g,"debuff","enemy2");var invalid_applied=applied.duplicate(true);invalid_applied.source_event_group="borrowed"
			ck(Plan.lasting_result(applied) and not Plan.lasting_result(invalid_applied),"only exact status result enters persistent layer "+key)
			applied.refreshed=false
			ck(not Plan.lasting_result(applied),"unrefreshed old state does not restart layer "+key)
			var state=applied.duplicate(true);state.merge({"turns":5,"status_group":GROUPS[id],"tick_group":"NULL","target_seat":"enemy2"})
			var unit={"id":"enemy2","hp":100,"source_appearance":LOOKS.enemy2,"school_support_status":{id:state}}
			ck(Plan.lasting_states(unit).get(id)==5 and Plan.state_rank(unit,id)==g,"retained actual rank and duration independent of raw source duration "+key)
			state.target_seat="enemy1";ck(not Plan.lasting_states(unit).has(id),"wrong receiver state never draws "+key);state.target_seat="enemy2"
			if id!="300067":
				var tick=result(id,g,"damage","enemy2");tick.merge({"phase":"tick","source_status_group":GROUPS[id],"source_event_group":"NULL"},true)
				ck(Plan.dot_tick(tick) and Plan.advanced_tick_receipt({"units":[unit]},LOOKS,[tick],0),"one genuine-state periodic receipt on actual receiver "+key)
				tick.source_pet_uid="foreign";ck(not Plan.advanced_tick_receipt({"units":[unit]},LOOKS,[tick],0),"periodic replacement UID rejected "+key)
			# Missing current row never borrows the first grade.
			var absent=Plan.choose_route_grade(id,g,true,func(_id,_grade):return {})
			ck(absent.rank==g and absent.route.is_empty(),"missing current route never downgrades "+key)
	var exceptional=make_cast("300042",81,fx.describe("300042",81),["enemy2"])
	ck(Plan._status_spec("300042",81).is_empty() and Plan.plan([exceptional],0,{},point,point,LOOKS,snapshot).is_empty(),"extra raw 81 not admitted")
	fx.free();print("SHURA_GRADED_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"scope":"36 actual source ranks; controlled receipt binding only; no recovered art"}));quit(0 if errors.is_empty() else 1)
