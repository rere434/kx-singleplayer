extends SceneTree
## All six user-authorized original control recipes. Controlled outcomes only.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"300026":true,"300526":true,"300027":true,"300028":true,"300075":true,"300076":true}
const GROUPS={"300026":"magic300526_statuslast","300526":"magic300526_statuslast","300027":"magic_300027_sta","300028":"magic_300028_sta","300075":"magic_300028_sta","300076":"NULL"}
const PEER={"300026":"300526","300526":"300026","300027":"300076","300076":"300027","300028":"300075","300075":"300028"}
const LOOKS={"hero1":"player_0001","hero2":"player_0003","enemy1":"monster_400","enemy2":"monster_480","enemy3":"monster_469","enemy4":"monster_101","enemy5":"monster_278"}
var snap={"units":[]}
var checks=0
var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("SHURA_RANK_CONTROL_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func onecast(id:String,g:int,r:Dictionary,picks:Array)->Dictionary:
	return {"kind":"cast","skill":id,"rank":g,"actor":"hero1","target":picks[0],"control_targets":picks,"target_count":picks.size(),"source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"target_body":LOOKS[picks[0]],"source_route":r}
func outcome(c:Dictionary,dst:String)->Dictionary:
	return {"kind":Plan.CONTROL_KINDS[c.skill],"skill":c.skill,"active_skill":c.skill,"rank":c.rank,"attempt_rank":c.rank,"actor":c.actor,"target":dst,"source_id":c.actor,"source_body":c.source_body,"source_appearance":c.source_body,"source_pet_key":"","source_pet_uid":"","target_body":LOOKS[dst],"source_status_group":GROUPS[c.skill],"source_event_group":"NULL","refreshed":true,"amount":5}
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var src=str(a[0]);var n=Native.routes_from_source(src,IDS);var refs=Plan.graded_status_refs(src)
	var fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,IDS)
	for key in LOOKS:snap.units.append({"id":key,"side":"ally" if key.begins_with("hero") else "enemy","hp":100,"source_appearance":LOOKS[key]})
	ck(n.size()==72,"72 original ordinary MagicType source rows")
	for id in IDS:
		for g in range(1,13):
			var key=id+":"+str(g);var r=fx.describe(id,g);var tail="" if g<=2 else "_"+str(mini(5,ceili(float(g)/2.)))
			var names=["conjure-xiuluo"+tail];var sound=""
			match id:
				"300026":names.append("skill064")
				"300526":names.append_array(["magic_300526_screen"+tail,"magic_300526_hit"+tail]);sound="sound/skill-xl-xslh.wav"
				"300027","300076":names.append_array(["magic_300027_screen"+tail,"magic_300027"+tail]);sound="sound/skill-xl-xsfl.wav"
				"300028","300075":names.append_array(["magic_300028_screen"+tail,"magic_300028"+tail]);sound="sound/skill-xl-xsxt.wav"
			ck(r==n.get(key) and r.groups.map(func(q):return q.name)==names and r.sounds==({} if sound=="" else {"attack":sound}) and int(r.actions.uAtkAction)==611 and int(r.actions.uAtkDelay)==1000 and int(r.actions.uHitAction)==320 and int(r.actions.uHitCount)==1 and int(r.actions.bHasFly)==(1 if id=="300026" else 0),"exact native cast route "+key)
			var rr=refs.get(key,{})
			ck((rr.get("null_state",false) and not rr.has("state") if id=="300076" else rr.get("state",{}).get("name")==GROUPS[id]) and not rr.has("event"),"actual grade-specific state and NULL period "+key)
			ck(r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs(id,g)==([] if sound=="" else [sound]),"actual sample own missing source only "+key)
			var cap=1 if id in Plan.NEW_CONTROL else [2,2,3,3,3,4,4,4,5,5,5,5][g-1]
			var picks=["enemy2","enemy1","enemy3","enemy4","enemy5"].slice(0,cap)
			var c=onecast(id,g,r,picks);var ev=[c]
			for dst in picks:ev.append(outcome(c,dst))
			var p=Plan.plan(ev,0,r.actions,point,point,LOOKS,snap)
			ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==picks and p.effect_time.size()==cap and p.effect_time.values().all(func(t):return is_equal_approx(float(t),1.)),"only the actual newly controlled recipients "+key)
			var bad=c.duplicate(true);bad.control_targets=[picks[0],picks[0]];bad.target_count=2
			ck(Plan.plan([bad,ev[1]],0,r.actions,point,point,LOOKS,snap).is_empty(),"duplicate attempt rejected "+key)
			bad=c.duplicate(true);bad.control_targets=["enemy2","enemy1","enemy3","enemy4","enemy5","hero2"];bad.target_count=6
			ck(Plan.plan([bad,ev[1]],0,r.actions,point,point,LOOKS,snap).is_empty(),"oversized/nonenemy attempt blocked "+key)
			bad=ev[1].duplicate(true);bad.source_body="unrelated"
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong caster body rejected "+key)
			bad=ev[1].duplicate(true);bad.rank=2 if g==1 else 1
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong fresh rank rejected "+key)
			bad=ev[1].duplicate(true);bad.source_status_group="unrelated"
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong raw status group rejected "+key)
			bad=ev[1].duplicate(true);bad.kind="resist"
			ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).pulses[0].contacts.is_empty(),"resist no fictional contact "+key)
			var d=ev[1].duplicate(true);var previous=PEER[id];var prev_rank=2 if g==1 else 1
			d.merge({"active_skill":previous,"rank":prev_rank,"source_id":"hero2","source_body":LOOKS.hero2,"source_appearance":LOOKS.hero2,"source_status_group":GROUPS[previous],"refreshed":false},true)
			var st=d.duplicate(true);st.merge({"turns":5,"status_group":GROUPS[previous],"tick_group":"NULL","target_seat":d.target},true)
			var old=snap.duplicate(true)
			var u=old.units.filter(func(q):return q.id==d.target)[0]
			if Plan.SLEEP_STATUS.has(previous):
				u.merge({"shura_sleep":5,"shura_sleep_id":previous,"shura_sleep_proof":st},true)
			else:u.school_control_status={previous:st}
			p=Plan.plan([c,d],0,r.actions,point,point,LOOKS,old)
			ck(p.effect_time=={1:1.} and p.retained_indices==[1] and p.pulses[0].contacts.is_empty() and not Plan.lasting_result(d),"retained older same-kind proof gets no new hit/state refresh "+key)
			ck(Plan.lasting_states(u)=={previous:5} and Plan.state_rank(u,previous)==prev_rank,"old actual source and grade remain "+key)
			st.target_seat="enemy5"
			ck(Plan.lasting_states(u).is_empty() and Plan.plan([c,d],0,r.actions,point,point,LOOKS,old).effect_time.is_empty(),"wrong saved receiver proof blocks state and fallback "+key)
			var missing=Plan.choose_route_grade(id,g,true,func(_id,_grade):return {})
			ck(missing.rank==g and missing.route.is_empty(),"exact missing rank no I borrowing "+key)
	fx.free();print("SHURA_RANK_CONTROL_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"scope":"72 actual source recipes, controlled fresh/retained/failed proofs only"}));quit(0 if errors.is_empty() else 1)
