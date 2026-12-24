extends SceneTree
## Real source routes and original sound file, controlled authoritative-event
## fixtures. No claimed acquired skill, actual fight or new HP/GP calculation.
const C=preload("res://fx/immortal_compound_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const A=preload("res://app/arena.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var routes={};var state_refs={};var facts={}
var looks={};var snap={};var seen=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_COMPOUND_FAIL ",msg)
func _initialize():run.call_deferred()
func chest(id:String)->Vector2:return Vector2(80+int(id.trim_prefix("enemy"))*80,100)
func foot(id:String)->Vector2:return chest(id)+Vector2(0,30)
func fixture(id:String,grade:int)->Array:
	looks={"hero1":"player_0001"}
	var units=[{"id":"hero1","side":"ally","source_appearance":"player_0001","hp":2000,"god_rank":19,"max_god_power":1600,"god_power":900}]
	var names=["monster_400","monster_480","monster_443","monster_404","monster_429","monster_101"]
	for i in names.size():
		var key="enemy"+str(i+1);looks[key]=names[i];units.append({"id":key,"side":"enemy","hp":1200,"source_appearance":names[i],"school_support_status":{}})
	snap={"units":units}
	var picks=[]
	for i in C.CAPS[id][grade-1]:picks.append("enemy"+str(i+1))
	var cast={"kind":"cast","skill":id,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"target":picks[0],"target_body":looks[picks[0]],"rank":grade,"learned_immortal":true,"amount":C.MP[id],"gp_cost":500,"gp_before":900,"gp_after":400,"source_route":routes[id+":"+str(grade)],"immortal_compound_targets":picks,"target_count":picks.size()}
	var e=[cast]
	for pick in picks:
		e.append({"kind":"debuff","skill":id,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"target":pick,"target_body":looks[pick],"rank":grade,"attempt_rank":grade,"refreshed":true,"amount":3,"percent":-C.PCTS[id][grade-1],"compound_stats":C.stats_for(id,grade),"source_status_group":"buff507","source_event_group":"NULL"})
	return e
func plan(e:Array)->Dictionary:return C.plan(snap,looks,e,0,chest,foot)
func wrong(e:Array,index:int,key:String,value)->bool:
	var q=e.duplicate(true);q[index][key]=value;return plan(q).is_empty()
func make_state(e:Dictionary,turns:int)->Dictionary:
	return {"rank":e.rank,"turns":turns,"percent":e.percent,"compound_stats":e.compound_stats,"source_id":e.source_id,"source_body":e.source_body,"source_appearance":e.source_appearance,"target_body":e.target_body,"target_seat":e.target,"status_group":"buff507","tick_group":"NULL"}
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var source=args[0];routes=N.routes_from_source(source,C.NAMES);state_refs=S.graded_status_refs(source)
	ck(routes.size()==36,"36 actual rank routes from source")
	for id in C.NAMES:
		for grade in range(1,13):
			var key=id+":"+str(grade);var route=routes.get(key,{})
			ck(C.original(id,grade,route),"exact original action/group/audio "+key)
			ck(state_refs.get(key,{}).get("state",{}).get("name")=="buff507" and not state_refs[key].has("event") and S.requires_exact_grade(id),"separate actual persistent status; true NULL tick "+key)
			var e=fixture(id,grade);var p=plan(e)
			ck(not plan(JSON.parse_string(JSON.stringify(e))).is_empty(),"same real values after JSON cold read "+key)
			ck(not p.is_empty() and p.pulses.size()==1 and p.pulses[0].contacts.size()==e[0].target_count and p.labels.size()==e[0].target_count and p.fresh.size()==e[0].target_count,"one actual source hit per chosen real target "+key)
			ck(p.get("motions")==[{"code":612,"at":0.}] and is_equal_approx(float(p.get("first_impact",-1)),1.8),"one source cast and 1.8 s first impact "+key)
			ck(wrong(e,0,"gp_after",401) and wrong(e,0,"amount",C.MP[id]+1),"mistaken GP/MP denied "+key)
			ck(wrong(e,1,"target_body","monster_other") and wrong(e,1,"rank",0) and wrong(e,1,"percent",123),"wrong true identity, rank and sign denied "+key)
			ck(wrong(e,1,"compound_stats",{"fake":-4}) and wrong(e,1,"source_event_group","fake_tick"),"two exact attributes and no periodic animation "+key)
			var q=e.duplicate(true);q.append(q[-1]);ck(plan(q).is_empty(),"duplicate compound event denied "+key)
			q=e.duplicate(true);q[1].kind="damage";ck(plan(q).is_empty(),"no fabricated HP damage "+key)
			q=e.duplicate(true);q[0].immortal_compound_targets[1]=q[0].immortal_compound_targets[0];ck(plan(q).is_empty(),"duplicate targets denied "+key)
			q=e.duplicate(true);q[1].source_body="player_0003";ck(plan(q).is_empty(),"other caster body denied "+key)
			var st=make_state(e[1],2);snap.units[1].school_support_status[id]=st
			ck(S.lasting_states(snap.units[1]).get(id)==2 and S.state_rank(snap.units[1],id)==grade,"actual own-state rank and duration "+key)
			snap.units[1].school_support_status[id].target_seat="enemy2"
			ck(not S.lasting_states(snap.units[1]).has(id),"state on wrong body/seat denied "+key)
		var e=fixture(id,1);var old=fixture(id,12)[1];e=fixture(id,1) # same deterministic bodies
		var prior=make_state(old,2);snap.units[1].school_support_status[id]=prior
		e[1].rank=12;e[1].refreshed=false;e[1].amount=2;e[1].percent=old.percent;e[1].compound_stats=old.compound_stats
		var p=plan(e)
		ck(not p.is_empty() and p.pulses[0].contacts.size()==e[0].target_count-1 and 1 not in p.fresh,"valid retained higher state has label but no fresh hit "+id)
		snap.units[1].school_support_status.clear()
		ck(plan(e).is_empty(),"fake retained state rejected "+id)
		e=fixture(id,12)
		e[1]={"kind":"resist","skill":id,"actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"target":"enemy1","target_body":looks.enemy1,"rank":12}
		p=plan(e)
		ck(not p.is_empty() and p.labels.get(1)=="抵抗" and 1 not in p.fresh and p.pulses[0].contacts.size()==4,"true immunity has no new hit/state "+id)
		e.append({"kind":"god_power_gain","skill":"","actor":"hero1","target":"hero1","source_body":looks.hero1,"god_rank":19,"max_god_power":1600,"gp_before":400,"gp_after":430,"amount":30})
		ck(C.gain_label(snap,looks,e,e.size()-1)=="神力 +30","one coherent actual GP recovery "+id)
		e[-1].gp_before=900;ck(C.gain_label(snap,looks,e,e.size()-1).is_empty(),"wrong GP recovery denied "+id)
		e=fixture(id,12);e[0].source_route=routes[id+":1"];ck(plan(e).is_empty(),"do not borrow lower grade route "+id)
	# Actual local media route in a presentation-only fixture. The source audio
	# is read from the user's sample, no sound or artwork is synthesized.
	var fx=FX.new();root.add_child(fx);ck(fx.setup(source,args[1]),"actual local cache setup")
	N.install(fx,source,C.NAMES)
	for id in C.NAMES:
		var e=fixture(id,12);var p=plan(e)
		seen.clear()
		var cb=func(s,phase,code):seen.append([s,phase,code])
		fx.action_cue.connect(cb)
		var old_sound=fx.issued_sounds;var old_art=fx.issued_fx
		ck(fx.play_skill(id,chest("hero1"),chest("enemy1"),12,p.pulses),"actual source presentation accepted "+id)
		ck(fx.issued_sounds==old_sound+1 and fx.audio.last_ref.to_lower()=="sound/tskill-magic.wav","actual single original WAV request "+id)
		ck(seen==[[id,"attack",612]],"only one source attack before impact "+id)
		fx._process(1.79);ck(seen.size()==1,"no premature native hit "+id)
		fx._process(.02);ck(seen==[[id,"attack",612],[id,"hit",320]],"single native source hit for all five recipients "+id)
		ck(fx.issued_fx==old_art,"actual sample lacks all named layers, no substitutes "+id)
		facts[id]={"one_source_sound":true,"hit_contacts":p.pulses[0].contacts.size(),"native_beats":seen.duplicate(true),"actual_group_coverage":fx.material_notice(id,12)}
		fx.action_cue.disconnect(cb);fx.retire_turn_fx()
	fx.free()
	print("IMMORTAL_COMPOUND_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"facts":facts,"scope":"real source routes/status/audio with controlled receipts, not actual gained combat"}))
	quit(0 if errors.is_empty() else 1)
