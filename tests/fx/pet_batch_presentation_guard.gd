extends SceneTree
## Actual original source rows + actual accepted simulated actions in explicitly
## controlled battle shells. No original seven creature bodies exist here.
const P=preload("res://fx/pet_batch_presentation.gd")
const C=preload("res://game/pet_batch_art_contract.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const Art=preload("res://game/pet_arts.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const A=preload("res://app/arena.gd")
const Fx=preload("res://fx/skill_fx.gd")
const Proof=preload("res://fx/native_effect_lists.gd")
class AuthoredMissingMotion extends Node2D:
	var unit_id="monster_465"
	func has_source_action(_code:int)->bool:return false
var checks:=0
var errors:Array=[]
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:errors.append(msg);printerr("BATCH_FX_FAIL ",msg)
	return ok
func done():
	print("PET_BATCH_PRESENTATION_GUARD ",JSON.stringify({"checks":checks,"failed":errors,"controlled":true,"original_pet_bodies":0,"original_pet_groups":0}))
	quit(0 if errors.is_empty() else 1)
func make(m,sid:String,n:int):
	var b=Book.new();b.setup()
	var s=Sim.new().setup(b);s.start({},21)
	var u=s.units.pet1;var id=C.SPEC[sid][0];var body="monster_"+C.SPEC[sid][2];var uid="fixture-"+sid
	u.merge({"source_type":sid,"source_appearance":body,"auto_template":"hatched_catalog","birth_source_uid":uid,"source_pet_id":"fixture","attack":400,"atk":400,"hp":5000,"max_hp":5000,"mp":3000,"max_mp":3000,"skills":[id]},true)
	var r=m.grades[id][n].duplicate(true);r.merge({"appearance":body,"species_id":sid,"source_pet_key":"fixture","source_pet_uid":uid,"policy":m.policy.duplicate(true)},true)
	u[C.KEY]=r.duplicate(true);s._pet_rows["fixture"]={id:r}
	var foe=s.units.enemy1.duplicate(true)
	for i in range(1,11):
		var v=foe.duplicate(true);v.id="enemy"+str(i);v.hp=5000;v.max_hp=5000;v.def=0;v.core_evade=0;s.units[v.id]=v
	s.order=["pet1","hero1","hero2","pet2"]
	for i in range(1,11):s.order.append("enemy"+str(i))
	s.actor="pet1";s.pos=0
	for id_ in ["hero1","hero2","pet2"]:s.units[id_].weak=2
	return s
func appearances(snap:Dictionary)->Dictionary:
	var out={}
	for u in snap.units:out[u.id]=u.source_appearance
	return out
func first_cast(events:Array,id:String)->int:
	for i in events.size():
		if events[i].get("kind")=="cast" and events[i].get("skill")==id:return i
	return -1
func root_proof_fixture():
	# Authored tiny non-original fixture to validate byte/membership guard
	# only; never passed into pet presentation or claimed as a model render.
	var src=ProjectSettings.globalize_path("user://direct-proof-fixture")
	var cache=ProjectSettings.globalize_path("user://direct-proof-fixture-cache")
	var key="authored_probe";var rel="magic/"+key;var dir=src.path_join("c3/effect/"+rel)
	DirAccess.make_dir_recursive_absolute(dir);DirAccess.make_dir_recursive_absolute(cache.path_join("atlases"))
	var file=dir.path_join("1.c3");var f=FileAccess.open(file,FileAccess.WRITE);f.store_string("authored source-verifier fixture, not a decoded C3");f.close()
	var atlas=cache.path_join("atlases/probe.webp");var im=Image.create(2,2,false,Image.FORMAT_RGBA8);im.fill(Color.RED);im.save_webp(atlas)
	var manifest={"schema":"kx.pet-batch-media-source/1","scope":"independent_pet_source_candidates_only","required_groups":[key],"media_proofs":{key:{"status":"ready","source_bound":true,"source_scope":"root","source_group_path":rel,"source_files":[[rel+"/1.c3",FileAccess.get_size(file),FileAccess.get_sha256(file)]],"atlas_sha256":FileAccess.get_sha256(atlas)}}}
	var group={key:{"status":"ready","source":"root/c3/effect/"+rel,"source_content_signature":"a".repeat(64),"src":"atlases/probe.webp","cellW":2,"cellH":2,"cols":1,"frames":1,"fps":1,"duration":1,"displayW":2,"screenScale":1,"anchor":[.5,.5],"extra":{"inferMaterialLayers":[]}}}
	var v=Proof.new();v.setup_pet_direct(src,cache,manifest,"exact_embedded_name_only")
	ck(v.check_child(key,group).ok,"authored verifier fixture exact byte proof accepted (no rendering)")
	v.setup_pet_direct(src,cache,manifest,"same_number_preview_allowed")
	ck(not v.check_child(key,group).ok,"inferred mode cannot authorize original direct group")
	f=FileAccess.open(file,FileAccess.WRITE);f.store_string("different bytes");f.close()
	v.setup_pet_direct(src,cache,manifest,"exact_embedded_name_only")
	ck(not v.check_child(key,group).ok,"source same name changed bytes cannot use stale prepared atlas")
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not ck(source.is_absolute_path() and OS.get_environment("HOME").get_file().begins_with("kx-batch-fx-"),"isolated original source guard"):done();return
	var art=Art.new();art.load_local(source);var m=art.batch
	var routes=N.routes_from_source(source,P.NAMES)
	if not ck(C.SPEC.keys().filter(func(k):return P.NAMES.has(C.SPEC[k][0])).all(func(k):return m.species.has(k)) and P.NAMES.keys().all(func(k):return m.grades.get(k,{}).size()==9) and routes.size()==54,"actual six source routes, 54 ranks and seven species"):done();return
	for sid in P.NAMES:
		for n in range(1,10):
			var r=routes.get(sid+":"+str(n),{});var field_names=P.active_refs(r).map(func(g):return g.name)
			ck(r==C.route(sid) and not "pet_fire" in field_names and r.sounds.is_empty(),"exact active route/raw dormant group "+sid+":"+str(n))
	var saved={};var tested=0
	for species in C.SPEC:
		if not P.NAMES.has(C.SPEC[species][0]):continue
		for n in [1,9]:
			var id=C.SPEC[species][0];var sim=make(m,species,n);var target="hero1" if id in [C.SHIELD,C.CLEANSE] else "enemy2"
			var snap=sim.snapshot();var before=snap.duplicate(true);var shapes=appearances(snap);var z=sim.act(id,target);var start=first_cast(z.get("events",[]),id);var route=routes[id+":"+str(n)]
			if not ck(z.ok and start>=0,"actual accepted controlled act "+species+":"+str(n)):continue
			var plan=P.plan(snap,shapes,z.events,start,route)
			if not ck(not plan.is_empty(),"true original route/actual model receipt accepted "+species+":"+str(n)):continue
			tested+=1
			ck(snap==before and plan.motion==(401 if id in C.DIRECT else 950) and plan.target_motion==(320 if id in C.DIRECT else 0) and plan.hit_at==(1. if id in C.DIRECT else 0.) and plan.selected==z.events[start].batch_targets,"one original beat and no snapshot mutation "+species+":"+str(n))
			var wrong=z.events.duplicate(true);wrong[start].source_pet_uid="different"
			ck(P.plan(snap,shapes,wrong,start,route).is_empty(),"wrong actual owned individual rejected")
			wrong=z.events.duplicate(true);wrong[start].batch_targets.append("enemy10")
			ck(P.plan(snap,shapes,wrong,start,route).is_empty(),"invented extra target rejected")
			var wrong_shape=shapes.duplicate();wrong_shape[plan.actor]="monster_unrelated"
			ck(P.plan(snap,wrong_shape,z.events,start,route).is_empty(),"borrowed visible body rejected")
			if id in C.DIRECT:
				var bare=[z.events[start]]
				var silent=P.plan(snap,shapes,bare,0,route)
				ck(not silent.is_empty() and silent.hits.is_empty() and silent.results.is_empty(),"cast without any contact proof never creates a native hit")
			var other=route.duplicate(true);other.actions.uAtkAction="401" if id not in C.DIRECT else "901"
			ck(P.plan(snap,shapes,z.events,start,other).is_empty(),"borrowed source action rejected")
			if species=="100800" and n==9:saved={"snap":snap,"shapes":shapes,"events":z.events,"start":start,"route":route}
	if not ck(tested==14 and not saved.is_empty(),"all seven actual controlled endpoints"):done();return
	# Original source and mechanics accepted, but actual seven bodies/cache are
	# absent. Real presentation adapter must display no effect/motion/audio.
	var arena=A.new();root.add_child(arena);arena.size=Vector2(900,570)
	arena.sk_fx=Fx.new();arena.add_child(arena.sk_fx);arena.sk_fx.setup(source,"user://absent-cache")
	arena.sk_fx.routes=routes;arena.source_state=saved.snap;arena.actor_sources=saved.shapes
	arena.play_events(saved.events)
	ck(arena.toast.contains("缺原身体") and arena.sk_fx.issued_fx==0 and arena.sk_fx.issued_sounds==0,"actual stage missing original body and exact cache remains silent")
	var absent=AuthoredMissingMotion.new();arena.add_child(absent);arena.actors.pet1=absent;arena.loaded.pet1=true;arena.flags.pet1={};arena.clips.pet1=0;arena._seat_generation.pet1=0
	P.present(arena,saved.events,saved.start)
	ck(arena.toast.contains("缺自身950动作") and arena.sk_fx.issued_fx==0 and arena.sk_fx.issued_sounds==0,"controlled missing 950 never borrows 401 or a skill effect")
	arena.sk_fx.audio.shutdown();arena.free()
	root_proof_fixture()
	done()
