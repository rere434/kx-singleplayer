extends SceneTree
## Controlled event contracts built from real original source rows. The
## event fixtures are not actual learned combat/paid saves.
const P=preload("res://fx/immortal_tiger_rainbow_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const Arena=preload("res://app/arena.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[];var routes={};var looks={};var snap={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("TIGER_RAINBOW_RECEIPT_FAIL ",msg)
func _initialize():run.call_deferred()
func point(id:String)->Vector2:return Vector2(90+float(id.to_utf8_buffer()[id.length()-1]),80)
func target(u:Dictionary)->Dictionary:
	return {"target":u.id,"target_id":u.id,"target_seat":u.id,"target_body":u.source_appearance,"target_pet_key":str(u.get("source_pet_id","")),"target_pet_uid":str(u.get("assist_uid",""))}
func fixture(id:String,g:int,count_:int=3,evade_:bool=false)->Array:
	var owner={"id":"hero1","side":"ally","source_appearance":"player_0001","mp":240,"hp":1500,"max_hp":1500,"god_power":800,"max_god_power":1200,"god_rank":16}
	var units=[owner];looks={"hero1":"player_0001"}
	for i in range(1,count_+1):
		var who="enemy"+str(i);var look=["monster_400","monster_480","monster_429"][i-1]
		var u={"id":who,"side":"enemy","source_appearance":look,"hp":1000,"max_hp":1000}
		units.append(u);looks[who]=look
	var ray=id==P.RAINBOW;var picks=[]
	if ray:
		for i in range(count_,0,-1):picks.append("enemy"+str(i))
	else:picks=["enemy1"]
	snap={"units":units,"yuanying":{"active":"hero"}}
	var src={"kind":"cast","actor":"hero1","source_id":"hero1","source_body":looks.hero1,"source_appearance":looks.hero1,"source_pet_key":"","source_pet_uid":"","skill":id,"active_skill":id,"rank":g,"learned_immortal":true,"source_mode":"official_direct" if ray else "actual_5670","percent":P.PCT[id][g-1],"source_visual_beats":3 if ray else 1}
	var c=src.duplicate(true);c.merge(target(owner if ray else units[1]),true)
	c.merge({"mp_before":240,"mp_after":240-P.MP[id],"mp_cost":P.MP[id],"amount":P.MP[id],"gp_before":800,"gp_after":500,"gp_cost":300,"source_route":routes[id+":"+str(g)],"target_count":picks.size(),"target_index":1})
	c["random_enemy_targets" if ray else "immortal_direct_targets"]=picks
	if not ray:c.merge({"max_hp_pct":P.WOUND[g-1],"source_status_group":"NULL","source_event_group":"NULL"})
	var out=[c]
	for i in picks.size():
		var rec=src.duplicate(true);rec.merge(target(units.filter(func(u):return u.id==picks[i])[0]),true)
		rec.merge({"kind":"damage","phase":"initial","amount":200,"target_index":i+1},true)
		if ray and evade_ and i==0:rec.merge({"kind":"evade","skill":"school_accuracy","incoming_skill":id,"amount":0},true)
		out.append(rec)
		if not ray:
			var st=rec.duplicate(true);st.erase("phase")
			st.merge({"kind":"debuff","scope":"immortal_max_hp_wound","stat":"immortal_max_hp_wound","attempt_rank":g,"refreshed":true,"amount":3,"turns":3,"max_hp_pct":P.WOUND[g-1],"max_hp_at_cast":1000,"basis":"live_max","rounding":"nearest","initial_loss":200,"status_group":"NULL","tick_group":"NULL","source_status_group":"NULL","source_event_group":"NULL","damage_per_turn":P.WOUND[g-1]*10},true)
			out.append(st)
	return out
func plan(e:Array)->Dictionary:return P.plan(snap,looks,e,0,point,point)
func bad(e:Array,i:int,key:String,value)->bool:
	var q=e.duplicate(true);q[i][key]=value
	return plan(q).is_empty()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	routes=Native.routes_from_source(a[0],P.NAMES);var refs=S.graded_status_refs(a[0])
	ck(S.requires_exact_grade(P.TIGER) and S.requires_exact_grade(P.RAINBOW),"strict real exact-grade media")
	for g in range(1,13):
		var e=fixture(P.TIGER,g);var p=plan(e)
		ck(not p.is_empty() and p.pulses.size()==1 and p.pulses[0].contacts[0].id=="enemy1" and p.pulses[0].at==1.,"white tiger one actual impact "+str(g))
		ck(not plan(JSON.parse_string(JSON.stringify(e))).is_empty(),"tiger actual event JSON shape")
		ck(refs.get(P.TIGER+":"+str(g),{}).get("null_state",false) and not refs.get(P.TIGER+":"+str(g),{}).has("event"),"actual white tiger NULL persistent/periodic")
		ck(bad(e,0,"gp_after",501) and bad(e,0,"amount",1) and bad(e,0,"mp_after",10) and bad(e,0,"source_mode","strict"),"tiger incorrect actual resources/mode")
		ck(bad(e,1,"source_body","player_0002") and bad(e,1,"target_body","monster_480") and bad(e,2,"max_hp_pct",25) and bad(e,2,"source_event_group","fake"),"tiger damaged body and source state guard")
		var duplicate=e.duplicate(true);duplicate.insert(2,duplicate[1].duplicate(true));ck(plan(duplicate).is_empty(),"no duplicated initial HP hit")
		var old=e[2].duplicate(true);snap.units[1].school_support_status={P.TIGER:old}
		ck(S.lasting_states(snap.units[1]).get(P.TIGER)==3 and "星煞3" in S.support_status(snap.units[1]),"tiger exact state and no group substitution")
		var tick=old.duplicate(true);tick.merge({"kind":"damage","phase":"tick","amount":old.damage_per_turn,"raw_max_hp_damage":old.damage_per_turn,"max_hp_basis":1000},true)
		ck(P.tick_valid(snap,looks,tick),"actual state-matching numeric tick")
		tick.source_body="not_owner";ck(not P.tick_valid(snap,looks,tick),"no other caster borrowed on tick")
		tick=old.duplicate(true);tick.merge({"kind":"damage","phase":"tick","amount":old.damage_per_turn,"raw_max_hp_damage":old.damage_per_turn+1,"max_hp_basis":1000},true)
		ck(not P.tick_valid(snap,looks,tick),"raw actual max HP wound receipt not invented")
		# True retained state; no new period/source group is manufactured.
		e[2].refreshed=false;ck(not plan(e).is_empty(),"retaining actual prior original state")
		snap.units[1].erase("school_support_status");ck(plan(e).is_empty(),"cannot claim unseen retained status")
		for actual_count in [1,2,3]:
			e=fixture(P.RAINBOW,g,actual_count,false);p=plan(e)
			ck(not p.is_empty() and p.pulses.size()==3 and p.pulses.filter(func(x):return not x.contacts.is_empty()).size()==actual_count,"three source beats, only actual unique enemy contacts "+str(g)+"/"+str(actual_count))
			ck(not plan(JSON.parse_string(JSON.stringify(e))).is_empty(),"rainbow actual event JSON shape")
			ck(bad(e,0,"source_mode","strict") and bad(e,0,"gp_after",499) and bad(e,0,"source_visual_beats",4) and bad(e,1,"target_index",3 if actual_count<3 else 2),"strict lock and exact actual selected order")
			var rep=e.duplicate(true);rep.append(e[1].duplicate(true));ck(plan(rep).is_empty(),"one true damage per enemy")
			var evaded=fixture(P.RAINBOW,g,actual_count,true);var pe=plan(evaded)
			ck(not pe.is_empty() and pe.pulses[0].contacts.is_empty() and pe.pulses.filter(func(x):return not x.contacts.is_empty()).size()==actual_count-1,"actual evade is not hit")
			if actual_count>1:
				rep=e.duplicate(true);rep[0].random_enemy_targets[1]=rep[0].random_enemy_targets[0]
				ck(plan(rep).is_empty(),"no duplicate random foe")
	# Real original media asset availability remains separate from the
	# controlled receipts. No synthetic cache image or audio is introduced.
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual original local cache")
	Native.install(fx,a[0],P.NAMES)
	var e=fixture(P.RAINBOW,12,2,false);var p=plan(e);var cues=[]
	var cb=func(id,phase,code):cues.append([phase,code])
	fx.action_cue.connect(cb);var baseline=[fx.issued_fx,fx.issued_sounds]
	fx.play_skill(P.RAINBOW,point("hero1"),point("hero1"),12,p.pulses)
	ck(cues==[["intone",901],["attack",751],["hit",320]],"raw zero-time first actual target")
	fx._process(.14);ck(cues.size()==3,"no early second hit")
	fx._process(.02);ck(cues.size()==4 and cues[-1]==["hit",320],"actual second target after 150ms")
	fx._process(.15);ck(cues.size()==5 and cues[-1]==["back",0],"empty third contact produces no 320 cue")
	ck(fx.issued_fx==baseline[0] and fx.issued_sounds==baseline[1] and fx.missing_audio_refs(P.RAINBOW,12)==[P.SOUND],"cloud original missing graphics and WAV, no substitute")
	fx.action_cue.disconnect(cb);fx.retire_turn_fx();fx.free()
	print("TIGER_RAINBOW_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual original source rows and controlled receipt shapes, no actual learned combat claim"}))
	quit(0 if errors.is_empty() else 1)
