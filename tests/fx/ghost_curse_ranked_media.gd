extends SceneTree
## Actual original recipe and scoped receiver proof; controlled cases only.
const Native=preload("res://fx/native_pet_presentation.gd")
const Plan=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const IDS={"300012":true}
const LOOKS={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_101","enemy1":"monster_400","enemy2":"monster_480","enemy3":"monster_469","enemy4":"monster_278","enemy5":"monster_101"}
var snap={"units":[]}
var checks=0
var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("GHOST_CURSE_MEDIA_FAIL ",label)
func _initialize():run.call_deferred()
func point(_id:String)->Vector2:return Vector2(100,100)
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var src=str(a[0]);var n=Native.routes_from_source(src,IDS);var refs=Plan.graded_status_refs(src)
	var fx=FX.new();root.add_child(fx);fx.setup(src,str(a[1]));Native.install(fx,src,IDS)
	for key in LOOKS:snap.units.append({"id":key,"side":"enemy" if key.begins_with("enemy") else "ally","hp":100,"source_appearance":LOOKS[key]})
	ck(n.size()==12,"all 12 actual original ordinary roots")
	for g in range(1,13):
		var key="300012:"+str(g);var r=fx.describe("300012",g);var tail="" if g<=2 else "_"+str(mini(5,ceili(float(g)/2.)))
		ck(r==n[key] and r.groups.map(func(x):return x.name)==["conjure-xiuluo"+tail,"magic512_1"] and r.sounds.is_empty() and int(r.actions.uAtkAction)==611 and int(r.actions.uAtkDelay)==1000 and int(r.actions.uHitCount)==1 and int(r.actions.uHitAction)==320 and int(r.actions.uFlyIndex)==1,"exact original cast action/group/unsupported raw flight index "+key)
		ck(refs.get(key,{}).get("state",{}).get("name")=="magic512_2" and not refs[key].has("event"),"own actual status recipe and NULL event "+key)
		ck(r.groups.all(func(x):return not fx.groups.get(x.name,{}).has("src")) and not fx.groups.get("magic512_2",{}).has("src") and fx.missing_audio_refs("300012",g).is_empty(),"missing own sources; raw no audio "+key)
		var cap=[2,2,2,3,3,4,4,5,5,5,5,5][g-1]
		var picks=["enemy2","enemy1","enemy3","enemy4","enemy5"].slice(0,cap)
		var c={"kind":"cast","skill":"300012","actor":"hero1","target":"enemy2","rank":g,"source_route":r,"source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"target_body":LOOKS.enemy2,"ghost_curse_targets":picks,"target_count":cap}
		var ev=[c]
		for target in picks:ev.append({"kind":"debuff","skill":"300012","actor":"hero1","target":target,"source_id":"hero1","source_body":LOOKS.hero1,"source_appearance":LOOKS.hero1,"source_pet_key":"","source_pet_uid":"","target_body":LOOKS[target],"rank":g,"attempt_rank":g,"refreshed":true,"amount":2,"percent":10,"stat":"ghost_incoming_damage","scope":"reviewed_owned_ghost_direct","source_status_group":"magic512_2","source_event_group":"NULL"})
		var p=Plan.plan(ev,0,r.actions,point,point,LOOKS,snap)
		ck(p.get("pulses",[]).size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==picks and p.effect_time.size()==cap and p.effect_time.values().all(func(t):return t==1.),"actual enemy receipts only "+key)
		ck(Plan.support_label(ev[1]).begins_with("受野鬼直接攻击") and Plan.lasting_result(ev[1]),"labels exactly scoped ghost attacker, no claim universal damage "+key)
		var bad=ev[1].duplicate(true);bad.scope="all_direct"
		ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty() and not Plan.lasting_result(bad),"false generic incoming weakness rejected "+key)
		bad=c.duplicate(true);bad.ghost_curse_targets=["pet1"];bad.target="pet1";bad.target_body=LOOKS.pet1;bad.target_count=1
		ck(Plan.plan([bad,ev[1]],0,r.actions,point,point,LOOKS,snap).is_empty(),"owned friendly pet not a curse target "+key)
		bad=c.duplicate(true);bad.ghost_curse_targets=["enemy2","enemy2"];bad.target_count=2
		ck(Plan.plan([bad,ev[1]],0,r.actions,point,point,LOOKS,snap).is_empty(),"duplicate target rejected "+key)
		bad=ev[1].duplicate(true);bad.rank=2 if g==1 else 1
		ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong active stage rejected "+key)
		bad=ev[1].duplicate(true);bad.source_body="foreign"
		ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"wrong body rejected "+key)
		bad=ev[1].duplicate(true);bad.kind="damage"
		ck(Plan.plan([c,bad],0,r.actions,point,point,LOOKS,snap).effect_time.is_empty(),"curse never invents an extra damage receipt "+key)
		var old=ev[1].duplicate(true);var prev=2 if g==1 else 1;old.merge({"rank":prev,"refreshed":false,"source_id":"hero2","source_body":LOOKS.hero2,"source_appearance":LOOKS.hero2},true)
		var state=old.duplicate(true);state.merge({"turns":2,"status_group":"magic512_2","tick_group":"NULL","target_seat":"enemy2"},true)
		var before=snap.duplicate(true);var u=before.units.filter(func(x):return x.id=="enemy2")[0];u.school_support_status={"300012":state}
		p=Plan.plan([c,old],0,r.actions,point,point,LOOKS,before)
		ck(p.effect_time=={1:1.} and p.retained_indices==[1] and p.pulses[0].contacts.is_empty() and not Plan.lasting_result(old) and Plan.lasting_states(u)=={"300012":2} and Plan.state_rank(u,"300012")==prev,"actual older same status retains prior grade/identity with no new hit "+key)
		state.target_seat="enemy1";ck(Plan.lasting_states(u).is_empty() and Plan.plan([c,old],0,r.actions,point,point,LOOKS,before).effect_time.is_empty(),"stale receiver proof blocks lingering art "+key)
		var missing=Plan.choose_route_grade("300012",g,true,func(_id,_grade):return {})
		ck(missing.rank==g and missing.route.is_empty(),"no downgrade if actual grade absent "+key)
	fx.free();print("GHOST_CURSE_RANK_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"scope":"12 actual original ordinary recipes; controlled scoped actual receiver receipts; no damage synthesis"}));quit(0 if errors.is_empty() else 1)
