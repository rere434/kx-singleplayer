extends SceneTree
const C=preload("res://game/capture_system.gd")
const Rules=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
var good:=0
var failed:Array=[]
func ck(v:bool,k:String)->void:
	if v:good+=1
	else:failed.append(k);push_error(k)
func _initialize()->void:call_deferred("run")
func run()->void:
	var book=Rules.new();book.setup()
	var p:Dictionary=Growth.new().setup(book).new_profile()
	var sim=Sim.new().setup(book);var native:Dictionary=sim.start(p,400)
	var c=C.new();var before=p.duplicate(true)
	ck(c.error=="" and c.attach_profile(p).changed,"init and migrate")
	var original:Dictionary=p.duplicate(true);original.erase("capture");ck(original==before,"preserve existing pet choices")
	ck(not c.capture_preview(p,native,"enemy1").ok and c.capture_preview(p,native,"enemy2").code=="unverified","ordinary battle both not catchable")
	ck(c.roster(p).size()==3 and c.field_party(p).size()==2,"initial attached team")
	var other=p.duplicate(true);ck(c.begin_training(other).code=="profile","wrong profile cannot borrow active encounter")
	var start:Dictionary=c.begin_training(p)
	ck(start.ok and start.type_id=="200110" and start.avatar=="monster_101","explicit local training with verified appearance")
	ck(c.begin_training(p).code=="active","no overlapping training")
	var r=c.capture_preview(p,start,"wild")
	ck(r.ok and r.fee==0 and r.chance_bp==4500,"default local rates")
	var fake=start.duplicate(true);fake.actor="pet1"
	ck(c.attempt(p,fake,"wild",0).code=="turn","no capture on pet turn")
	ck(c.attempt(p,start,"enemy1",0).code=="target" and c.attempt(p,start,"boss",0).code=="target","unknown and BOSS not capable")
	ck(c.attempt(p,start,"wild",-2).code=="roll" and c.attempt(p,start,"wild",10000).code=="roll","RNG bounds")
	p.gold=9;c.cfg.local.fee_silver=10
	ck(c.attempt(p,start,"wild",0).code=="fee" and p.gold==9 and c.training_state().round==1,"no funds atomic")
	p.gold=29;c.cfg.local.min_hero_level=int(p.level)+1
	ck(c.attempt(p,start,"wild",0).code=="level" and p.gold==29,"local training level check")
	c.cfg.local.min_hero_level=1
	r=c.attempt(p,start,"wild",4500)
	ck(r.ok and not r.success and r.code=="miss" and p.gold==19 and c.cages(p).is_empty(),"exact half-open roll and fee")
	ck(c.attempt(p,start,"wild",0).code=="stale" and p.gold==19,"same-turn replay cannot duplicate")
	ck(c.training_turn(p,"weaken").code=="weakened" and c.capture_preview(p,c.training_state(),"wild").chance_bp==6500,"optional weakening only in training")
	ck(c.training_turn(p,"weaken").ok and c.training_turn(p,"weaken").code=="limit" and c.capture_preview(p,c.training_state(),"wild").chance_bp==8500,"weakening cap")
	r=c.training_turn(p,"capture",8499);var id:String=r.get("cage_id","")
	ck(r.ok and r.success and p.gold==9 and id!="" and c.cages(p).size()==1 and not p.pets.has(id),"caged not yet owned")
	ck(c.training_turn(p,"capture",0).code=="ended" and c.cages(p).size()==1 and p.gold==9,"successful training cannot pay again")
	c.cfg.local.fee_silver=0;c.cfg.local.cage_capacity=1
	var start2:Dictionary=c.begin_training(p)
	ck(c.attempt(p,start2,"wild",0).code=="cage_full","cage limit")
	ck(c.training_turn(p,"leave").ok and not c.training_turn(p,"weaken").ok,"leave without extra pet")
	var saved_cage:Dictionary=JSON.parse_string(JSON.stringify(p));p=saved_cage
	ck(c.attach_profile(p).ok and c.cages(p).size()==1 and c.training_state().is_empty(),"actual cage state JSON, no partial encounter carried")
	c.cfg.local.pet_capacity=3
	ck(c.release_cage(p,id).code=="party_full" and c.cages(p).size()==1,"full list keeps cage")
	c.cfg.local.pet_capacity=24
	r=c.release_cage(p,id)
	ck(r.ok and c.cages(p).is_empty() and p.pets[id].name=="火云老道" and not p.pets[id].deployed and p.pets[id].level==20,"release to bench; no free deployment")
	ck(not c.release_cage(p,id).ok and c.roster(p).size()==4,"one cage once")
	ck(c.deploy(p,id).code=="slots" and c.recall(p,"pet2").ok and not c.recall(p,"pet2").ok,"recall frees one slot")
	p.pets[id].level=int(p.level)+11;ck(c.deploy(p,id).code=="level","11 over owner refused")
	p.pets[id].level=int(p.level)+10;p.pets[id].loyalty=59;ck(c.deploy(p,id).code=="loyalty","loyalty59 refused")
	p.pets[id].loyalty=60
	ck(c.deploy(p,id).ok and c.deploy(p,id).code=="already_deployed","10 over and loyalty60 allowed")
	ck(c.field_party(p).size()==2 and p.pets[id].deployed and not p.pets.pet2.deployed,"current field list")
	ck(c.recall(p,"pet1").ok and c.deploy(p,"pet1").code=="level","old M1 level30 no silent recall but gated on redeploy")
	var sim2=Sim.new().setup(book);var single=sim2.start(p,321)
	ck(single.units.size()==5 and not sim2.units.has("pet1") and sim2.units.has("pet2") and "pet1" not in sim2.order,"recalled seat absent from turn sequence")
	var cast_pet:Dictionary=sim2.units.pet2
	ck(cast_pet.source_pet_id==id and cast_pet.source_type=="200110" and cast_pet.source_appearance=="monster_101" and cast_pet.name==p.pets[id].name,"caught pet name, type, actual model and storage key")
	ck(cast_pet.hp==p.pets[id].attrs.hp and cast_pet.spd==p.pets[id].attrs.spd and cast_pet.auto_template=="pet1" and "6101173" in cast_pet.skills and not "6101364" in cast_pet.skills,"model-specific moves and actual capture stats, not seat template")
	var actually_acted:=false
	for turn in 100:
		if sim2.result!="":break
		var a=sim2.auto_step()
		for e in a.events:
			if e.kind=="cast" and e.actor=="pet2":actually_acted=true
	ck(actually_acted,"new pet truly acted in battle")
	var real=OS.get_cmdline_user_args();var asset_path:String=real[0] if not real.is_empty() else ""
	if not asset_path.is_empty():
		var arena=preload("res://app/arena.gd").new();root.add_child(arena)
		arena.setup(asset_path,{"pet2":"monster_146"},single)
		var dg=arena.diagnostics()
		ck(dg.avatars.size()==5 and dg.avatars.pet2 and dg.avatar_sources.pet2=="monster_101" and not dg.avatar_sources.has("pet1"),"arena loaded captured model instead of old seated BOSS")
		await create_timer(.12).timeout
		root.remove_child(arena);arena.free()
		await create_timer(.15).timeout
	var saved_team:Dictionary=JSON.parse_string(JSON.stringify(p))
	ck(c.attach_profile(saved_team).ok and c.field_party(saved_team).size()==1 and c.field_party(saved_team)[0].id==id,"deployment persisted")
	ck(c.recall(saved_team,id).ok,"recall all pets")
	var zero=sim.start(saved_team,123)
	ck(zero.units.size()==4 and "pet1" not in sim.order and "pet2" not in sim.order and sim.auto_step().ok,"two heroes fight without phantom pets")
	var corrupt=saved_team.duplicate(true);corrupt.capture.version=3
	var copy=corrupt.duplicate(true);ck(not c.attach_profile(corrupt).ok and copy==corrupt,"unknown version rejected without writes")
	print("CAPTURE_TEST "+JSON.stringify({"checks":good+failed.size(),"failures":failed,"caged_id":id,"ordinary_enemy_probes":2,"gold_after_paid_miss_and_hit":saved_team.gold,"persisted_active_pet":id}))
	quit(0 if failed.is_empty() else 1)
