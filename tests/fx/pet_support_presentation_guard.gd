extends SceneTree
## Actual 5670 routes and controlled actual support Sim.act receipts. No
## real new source creature body is assumed or substituted.
const P=preload("res://fx/pet_support_presentation.gd")
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const Art=preload("res://game/pet_arts.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const A=preload("res://app/arena.gd")
const Fx=preload("res://fx/skill_fx.gd")
const Track=preload("res://fx/source_camera_track.gd")
var checks:=0
var errors=[]
var source=""
var model
var original_monsters={}
var routes={}
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("SUPPORT_PET_FX_FAIL ",msg)
	return ok
func done():
	print("PET_SUPPORT_PRESENTATION_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"controlled":true,"original_new_pet_bodies":0,"original_new_groups":0,"camera_runtime":false}))
	quit(0 if errors.is_empty() else 1)
func make(sid:String,n:int,policy_patch:Dictionary={},seed_:int=19):
	var b=Book.new();b.setup();b.pet_arts.monster_types=original_monsters.types.duplicate()
	var sim=Sim.new().setup(b);sim.start({},21)
	var id=C.SPEC[sid][0];var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid;var u=sim.units.pet1
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","attack":400,"atk":400,"hp":5000,"max_hp":5000,"mp":9000,"max_mp":9000,"skills":[id]},true)
	var row=model.grades[id][n].duplicate(true);var policy=model.policy.duplicate(true);policy.merge(policy_patch,true)
	row.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":policy},true)
	u[C.KEY]=row.duplicate(true);sim._pet_rows["fixture"]={id:row}
	var foe=sim.units.enemy1.duplicate(true)
	for i in range(1,9):
		var v=foe.duplicate(true);v.id="enemy"+str(i);v.hp=5000;v.max_hp=5000;v.mp=5000;v.max_mp=6000
		v.formation=1;v.erase("formation_state");v.source_type="100110" if i==1 else "unreviewed-fixture"
		if i==1:v.source_appearance="monster_400"
		v.original_monster_target=i==1 or i==2;v.original_monster_type=v.source_type;v.source_pet_id="";sim.units[v.id]=v
	for name_ in ["hero1","hero2","pet2"]:
		var q=sim.units[name_];q.max_mp=8000;q.mp=7900 if name_=="hero1" else 8000 if name_=="pet2" else 1000
	sim.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,9):sim.order.append("enemy"+str(i))
	sim.actor="pet1";sim.pos=0;sim.rng.seed=seed_
	return sim
func appearances(snap:Dictionary)->Dictionary:
	var out={}
	for u in snap.units:out[u.id]=u.source_appearance
	return out
func first_cast(events:Array,id:String)->int:
	for i in events.size():
		if events[i].get("kind")=="cast" and events[i].get("skill")==id:return i
	return -1
func action(sid:String,n:int,patch:Dictionary={},seed_:int=19)->Dictionary:
	var id=C.SPEC[sid][0];var sim=make(sid,n,patch,seed_);var targets=sim.targets(id)
	if targets.is_empty():return {}
	var target=targets[0];var snap=sim.snapshot();var shapes=appearances(snap);var z=sim.act(id,target);var start=first_cast(z.get("events",[]),id)
	if not z.get("ok",false) or start<0:return {}
	var route=routes[id+":"+str(n)];var plan=P.plan(snap,shapes,z.events,start,route,original_monsters)
	return {"id":id,"sim":sim,"snapshot":snap,"shapes":shapes,"events":z.events,"cast_index":start,"cast":z.events[start],"route":route,"plan":plan,"target":target}
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	if not ck(source.is_absolute_path() and OS.get_environment("HOME").get_file().begins_with("kx-support-pet-fx-"),"isolated support test"):done();return
	var art=Art.new();art.load_local(source);model=art.batch;routes=N.routes_from_source(source,P.NAMES);original_monsters=P.monster_catalog(source)
	if not ck(P.NAMES.keys().all(func(k):return model.grades.get(k,{}).size()==9) and routes.size()==63 and original_monsters.get("ok",false) and original_monsters.types==art.monster_types,"63 real new source routes and exact original monster type set"):done();return
	for id in P.NAMES:
		for n in range(1,10):
			var r=routes[id+":"+str(n)]
			ck(r==C.route(id) and r.actions.uHitCount=="1" and int(r.actions.uHitAction)==0 and r.sounds.is_empty(),"exact native silent one-beat/no target motion "+id+":"+str(n))
	var cases={"111300":C.PURIFY,"211200":C.HEAL_BOOST,"201800":C.DEF_BOOST,"403100":C.CRIT_BOOST,"211700":C.MANA_RESTORE,"202040":C.DAMAGE_BOOST,"300900":C.MANA_DRAIN,"301200":C.MANA_DRAIN}
	var saved={}
	for sid in cases:
		for n in [1,9]:
			var d=action(sid,n)
			if not ck(not d.is_empty(),"controlled real support action "+sid+":"+str(n)):continue
			if not ck(not d.plan.is_empty(),"actual source identity/resource and target receipt accepted "+sid+":"+str(n)):continue
			ck(d.plan.selected==d.cast.support_targets and d.plan.target_motion==0 and d.plan.motion==int(d.route.actions.uAtkAction) and d.plan.results.all(func(q):return not q.damage),"real support targets only, no fabricated HP contact")
			var changed=d.events.duplicate(true);changed[d.cast_index].source_pet_uid="fake"
			ck(P.plan(d.snapshot,d.shapes,changed,d.cast_index,d.route,original_monsters).is_empty(),"wrong owned UID fails")
			changed=d.events.duplicate(true);changed[d.cast_index].support_targets.append("enemy8")
			ck(P.plan(d.snapshot,d.shapes,changed,d.cast_index,d.route,original_monsters).is_empty(),"invented target fails")
			var other=d.route.duplicate(true);other.actions.uHitAction="320"
			ck(P.plan(d.snapshot,d.shapes,d.events,d.cast_index,other,original_monsters).is_empty(),"invented original bodily hit fails")
			if sid=="211700" and n==9:saved=d
	var purified=action("111300",9);var extended=action("111300",9,{"purify_mode":"client_explain"})
	ck(not purified.is_empty() and not purified.plan.is_empty() and purified.cast.target_count==3 and not extended.is_empty() and not extended.plan.is_empty() and extended.cast.target_count==5,"actual two explicit original-source target policies distinguish 3/5")
	if not purified.is_empty():
		var a=purified.events.filter(func(q):return q.get("art_scope")=="owned_divine_batch" and q.get("kind") in ["dispel","resist"])
		ck(a.any(func(q):return q.target=="enemy1" and q.target_is_original_monster and q.chance_pct==94) and a.any(func(q):return q.target=="enemy2" and not q.target_is_original_monster and q.chance_pct==70),"actual verified original monster receives monster chance; invented marker remains player chance")
		var bad=purified.events.duplicate(true)
		for q in bad:
			if q.get("kind") in ["dispel","resist"] and q.target=="enemy2":q.target_is_original_monster=true;break
		ck(P.plan(purified.snapshot,purified.shapes,bad,purified.cast_index,purified.route,original_monsters).is_empty(),"forged original monster status rejected")
	ck(action("111300",9,{"purify_mode":"strict"}).is_empty(),"strict conflicting source grade blocked prior to cast")
	var drain=action("300900",9);var client=action("300900",9,{"mana_drain_mode":"client_status"})
	ck(not drain.is_empty() and not drain.plan.is_empty() and not client.is_empty() and not client.plan.is_empty() and drain.cast.effective_mp_amount==3000 and client.cast.effective_mp_amount==2000,"actual guide/client mana-only values differ without fake status")
	ck(action("300900",9,{"mana_drain_mode":"strict"}).is_empty(),"strict conflicting mana grade blocked")
	if not ck(not saved.is_empty() and not saved.plan.is_empty() and not "pet1" in saved.plan.selected and saved.plan.hits.size()<saved.plan.selected.size() and saved.cast.source_camera==C.row(C.MANA_RESTORE,9).source_camera,"real capped missing mana / 0 no false effect and caster excluded"):done();return
	var changed=saved.events.duplicate(true)
	for e in changed:
		if e.get("kind")=="restore_mp":e.after_mp+=1;break
	ck(P.plan(saved.snapshot,saved.shapes,changed,saved.cast_index,saved.route,original_monsters).is_empty(),"wrong actual MP outcome rejected")
	changed=saved.events.duplicate(true);changed[saved.cast_index].source_camera.strCameraTrack_0="Camera22"
	ck(P.plan(saved.snapshot,saved.shapes,changed,saved.cast_index,saved.route,original_monsters).is_empty(),"modified original camera route not treated as source")
	var camera=Track.new();ck(camera.open(source).ok,"real camera source parser")
	for variant in [1,2]:
		var start_=camera.skill_route(C.MANA_RESTORE,9,0,variant);var end_=camera.skill_route(C.MANA_RESTORE,9,3,variant)
		ck(start_.ok and start_.frames.size()==1 and end_.ok and end_.frames.size()==31 and end_.ms==999,"true original EC variant diagnostic "+str(variant))
	ck(not P.owns_event([{"kind":"cast","skill":C.PURIFY,"actor":"enemy1"}],0) and not P.owns_event([{"kind":"cast","skill":C.MANA_DRAIN,"actor":"enemy2"}],0),"unmarked old same-ID actions retain prior path")
	var arena=A.new();root.add_child(arena);arena.size=Vector2(900,570);arena._appearance_root=source;arena.sk_fx=Fx.new();arena.add_child(arena.sk_fx);arena.sk_fx.setup(source,"user://absent-support-cache")
	# Deliberately independent original-live read: no mutation of old cache.
	arena.sk_fx.routes={C.MANA_RESTORE+":9":{"legacy_fixture_marker":true}}
	var prior=arena.sk_fx.routes.duplicate(true)
	arena.source_state=saved.snapshot;arena.actor_sources=saved.shapes
	arena.play_events(saved.events)
	ck(arena.toast.contains("缺原身体") and arena.toast.contains("原镜头候选不自动驱动") and arena.sk_fx.issued_fx==0 and arena.sk_fx.issued_sounds==0 and arena.stage_camera==null and arena.sk_fx.routes==prior,"actual Arena no original body/art/camera or old route mutation")
	arena.sk_fx.audio.shutdown();arena.free()
	done()
