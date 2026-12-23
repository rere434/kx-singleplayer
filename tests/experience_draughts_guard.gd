extends "res://tests/xp_gem_joint_routes.gd"
const Dose=preload("res://game/experience_draughts.gd")
const Alchemy=preload("res://game/alchemy.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const Rest=preload("res://game/local_rest.gd")
const Relief=preload("res://game/pet_relief.gd")
var model
var completed_relief=false
func put(path:String,v:Dictionary)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func paid(p:Dictionary,key:String,id:String)->bool:
	var q=model.quote(p,key,id)
	return q.ok and model.commit(p,q.token,func(_p):return {"ok":true}).ok
func real_win(p:Dictionary,seed:int,bind_yuan:bool=false)->Dictionary:
	var s=Sim.new().setup(book);s.start(p,seed)
	if bind_yuan and not s.enable_yuanying(p,source):return {}
	for i in 700:
		if s.result!="":break
		if not s.auto_step().ok:break
	return s.snapshot() if s.result=="win" else {}
func run():
	var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-experience-draught-guard-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not source.is_absolute_path():quit(2);return
	Y=load("res://game/yuan_ying.gd");B=load("res://game/breeder_policy.gd")
	book=Book.new()
	if not book.setup({"reward_xp":100}).ok:quit(3);return
	book.load_accessories(source);book.load_quality(source);book.load_sockets(source);book.load_durability(source);book.armor.load_local(source)
	growth=Growth.new().setup(book);growth.load_birth_source(source);book.vital_effects.load_source(source,growth.initials)
	model=Dose.new();var recipe=Alchemy.new()
	if not ck(model.load_source(source,growth.initials) and recipe.load_local(source,"","").ok and recipe.recipes.size()==73 and recipe.verified_herbs.size()==182 and model.items.size()==4,"exact 4 original products and 73 total recipes, 182 real herbs"):finish();return
	if "--atomic-only" in OS.get_cmdline_user_args():
		atomic_check();return
	for i in 4:
		var id=str(1100077+i);var r=recipe.recipes[str(11601+i)]
		ck(r.product==id and r.stat=="experience_pct" and r.amount==5*(i+1) and model.items[id].amount==r.amount,"guide distinct percentage "+id)
	var p=profile()
	if not ck(not p.is_empty() and not model.target(p,"pet/starter").is_empty(),"actual own source birth and +10% gem controlled fixture"):finish();return
	p.inventory["1100080"]=1;p.inventory["1100077"]=2
	var old=p.duplicate(true);var q=model.quote(p,"hero","1100080");model.cancel()
	ck(q.ok and not model.commit(p,q.token,func(_p):return {"ok":true}).ok and p==old,"preview cancel no use")
	q=model.quote(p,"hero","1100080")
	ck(q.ok and not model.commit(p,q.token,func(_p):return {"ok":false}).ok and p==old,"failed atomic write no potion")
	if not ck(paid(p,"hero","1100080") and paid(p,"pet/starter","1100077") and not model.check(p,"hero","1100077",model.now()).ok and not p.inventory.has("1100080") and int(p.inventory["1100077"])==1,"owned effects separately paid and no weaker refresh"):finish();return
	var bad=p.duplicate(true);bad.pets.duplicate=bad.pets.starter.duplicate(true)
	ck(model.target(bad,"pet/starter").is_empty(),"same birth UID in two rows is rejected")
	bad=p.duplicate(true);bad[Dose.KEY].owner.name="其他人"
	ck(model.ledger(bad,model.now()).is_empty(),"foreign owner rejected")
	bad=p.duplicate(true);bad[Dose.KEY].targets.hero.pct=21
	ck(model.ledger(bad,model.now()).is_empty(),"forged paid percentage rejected")
	ck(model.ledger(p,int(p[Dose.KEY].last_clock)-1).is_empty() and model.active_record(p,"hero",int(p[Dose.KEY].targets.hero.until)).is_empty(),"time rollback and natural expiry gates")
	var potion=Potion.new();var rest=Rest.new();put(Rest.LOCAL,{"rest_seconds":1});p.inventory[Potion.ID]=1
	if not ck(potion.prepare(source) and rest.prepare(source),"actual double potion/rest source"):finish();return
	var drink=potion.use(p,Rest.now())
	if not ck(drink.ok,"actual held double potion separate use"):finish();return
	p=drink.profile;var t=Rest.now();var reserved=rest.reserve(p,t)
	if not ck(reserved.ok and rest.begin(reserved.profile,t,reserved.nonce),"actual independent rest timing"):finish();return
	var cutoff=Time.get_ticks_msec()+6000
	while (rest.elapsed()<1100 or Rest.now()<t+1) and Time.get_ticks_msec()<cutoff:await process_frame
	var rested=rest.finish(reserved.profile,Rest.now())
	if not ck(rested.ok,"actual elapsed rest"):finish();return
	p=rested.profile;var snap=real_win(p,2026)
	if not ck(not snap.is_empty() and snap.get(Dose.RECEIPT,{}).get("pets",{}).has("starter"),"actual source-backed victory and actual pet receipt"):finish();return
	var base=p.duplicate(true);base.erase(Dose.KEY);var base_result=growth.claim_reward(base,snap,true)
	var future=p.duplicate(true);var wrong=snap.duplicate(true);wrong[Dose.RECEIPT].pets.starter.uid="forged"
	var invalid=growth.claim_reward(future,wrong,true)
	ck(invalid.ok and invalid.pet_xp_awarded==base_result.pet_xp_awarded,"foreign UID cannot add pet bonus, valid normal reward unaffected")
	var other=p.duplicate(true);var excluded=growth.claim_reward(other,snap,false)
	ck(excluded.ok and not excluded.has("experience_draught") and excluded.xp==100 and excluded.pet_xp_awarded.starter==40,"nonordinary reward cannot consume or apply these timed boosts")
	old=p.duplicate(true);var got=growth.claim_reward(p,snap,true)
	ck(got.ok and got.xp==330 and got.socket_xp_bonus==10 and got.rest_bonus_xp==100 and got.pet_xp_awarded.starter==82 and p.gold==old.gold+int(book.values.reward_gold) and p.wins==old.wins+1 and got.experience_draught.hero_pool==20 and got.experience_draught.pets.starter==2,"real victory: 100+100 double+100 rest+10 gem+20 draught, pet own 40+40+2 exactly")
	print("XP_DRAUGHT_STACK ",JSON.stringify(got))
	var y=profile();var formed=Y.quote(y,source)
	if not ck(formed.ok and Y.commit(y,source,formed,func(_p):return {"ok":true}).ok,"controlled actual Yuan formation at existing level threshold"):finish();return
	y.inventory["1100077"]=1;y.inventory["1100080"]=1
	if not ck(paid(y,"hero","1100077") and paid(y,"yuan","1100080"),"genuine exact two body payments"):finish();return
	snap=real_win(y,3126,true)
	if not ck(not snap.is_empty() and snap.has("yuanying"),"actual bound Yuan victory"):finish();return
	got=growth.claim_reward(y,snap,true)
	ck(got.ok and got.xp==92 and got.yuan_xp==36 and got.socket_xp_bonus==8 and got.experience_draught.hero_pool==4 and got.experience_draught.yuan_pool==6,"Yuan actual 80/30 pools; +4 hero,+6 Yuan,+8 hero gem once")
	var nursery=profile();nursery.inventory["1100078"]=1
	if not ck(B.change(nursery,true,func(_x):return {"ok":true}).ok and paid(nursery,"hero","1100078"),"actual independent breeder and paid hero drug"):finish();return
	snap=real_win(nursery,4126)
	if not ck(not snap.is_empty(),"actual ordinary breeder victory"):finish();return
	got=growth.claim_reward(nursery,snap,true)
	ck(got.ok and got.xp==0 and got.breeder_xp==110 and got.socket_xp_bonus==0 and got.experience_draught.breeder_pool==10,"actual breeder gets 110, no duplicated person or gem XP")
	put(Dose.LOCAL,{"mode":"client_table","apply_breeder":false,"duration_seconds":30})
	var fresh=Dose.new()
	ck(fresh.load_source(source,growth.initials) and fresh.items.values().all(func(a):return a.amount==100) and fresh.active_record(p,"hero",fresh.now()).pct==20,"explicit new table mode only; old paid rate frozen")
	ck(recipe.load_local(source,"","").ok and recipe.recipes["11601"].amount==100 and recipe.recipes["11604"].amount==100,"selected source-table 100% across all ranks")
	model=fresh;var other_n=profile();other_n.inventory["1100077"]=1
	if not ck(B.change(other_n,true,func(_x):return {"ok":true}).ok and paid(other_n,"hero","1100077"),"explicit future no breeder diversion mode"):finish();return
	snap=real_win(other_n,5126);got=growth.claim_reward(other_n,snap,true)
	ck(got.ok and got.xp==0 and got.breeder_xp==100 and not got.has("experience_draught"),"disabled paid breeder option never creates another body XP")
	put(Dose.LOCAL,{"enabled":false})
	fresh=Dose.new()
	ck(not fresh.load_source(source,growth.initials) and fresh.load_source(source,growth.initials,true) and fresh.active_record(p,"hero",fresh.now()).pct==20 and not fresh.available_item("1100077"),"future disable preserves paid effect but locks new use")
	ck(recipe.load_local(source,"","").ok and recipe.recipes.size()==69,"disable removes only four new recipes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dose.LOCAL));model=Dose.new();model.load_source(source,growth.initials)
	await relief_check()
	source_variant(recipe)
	finish()
func relief_check():
	# Isolated known source-backed demo roster for actual relief pool math, not
	# a new-player acquisition claim. The dummy build uses actual source actor.
	var role=Role.new();role.load_local(source)
	var p=role.candidate(growth,3,1,"候补经验夹具","experience").profile;p.level=70
	if not ck(p.pets.has("pet1") and p.pets.has("pet2") and p.pets.has("feed1"),"named old roster actually exists"):return
	p.pets.starter.deployed=false;p.pets.starter.erase("field_slot");p.pets.pet1.field_slot="pet1";p.pets.pet2.deployed=false;p.pets.pet2[Relief.KEY]=2;p.pets.feed1[Relief.KEY]=1
	p.inventory={"1100077":1,"1100080":2}
	if not ck(paid(p,"pet/pet1","1100077") and paid(p,"pet/feed1","1100080") and paid(p,"pet/pet2","1100080"),"all three existing owned UID receipts"):return
	var registry=preload("res://game/source_encounters.gd").new();registry.load_local(source)
	var s=Sim.new().setup(book);s.start(p,6126)
	var rot=Relief.new()
	if not ck(rot.prepare(s,p,registry) and rot.bank.has("feed1") and rot.bank.has("pet2"),"actual known source actors constructed for both reserves"):return
	s.relief=rot;var r=rot._replace(s,"feed1","manual")
	if not ck(r.kind=="pet_swap" and s.units.pet1.source_pet_id=="feed1","actual single reserve enters with original UID, other remains uncalled"):return
	for _i in 700:
		if s.result!="":break
		if not s.auto_step().ok:break
	if not ck(s.result=="win","actual rotated simulator victory"):return
	var snap=s.snapshot();var proof=snap[Dose.RECEIPT].pets
	ck(proof.has("pet1") and proof.has("feed1") and not proof.has("pet2") and snap.relief_participants==["pet1","feed1"],"receipt proves original and actual entered reserve only")
	var got=growth.claim_reward(p,snap,true)
	ck(got.ok and got.pet_xp_awarded.pet1==21 and got.pet_xp_awarded.feed1==24 and not got.pet_xp_awarded.has("pet2") and got.experience_draught.pets=={"pet1":1,"feed1":4},"each actual 20-share gets own 5%/20%; unentered reserve gets zero")
	completed_relief=true
func atomic_check():
	var p=profile();p.inventory["1100077"]=1
	if not ck(paid(p,"hero","1100077"),"paid real source dose in isolated controlled fixture"):quit(3);return
	var received=real_win(p,2026)
	if not ck(not received.is_empty(),"actual end-to-end simulation result"):quit(3);return
	var before=p.duplicate(true);var wrong=received.duplicate(true);wrong.relief_participants=["forged","not_owned"]
	ck(not growth.claim_reward(p,wrong,true).ok and p==before,"rejected reward proof leaves actual new drug ledger entirely unchanged")
	var got=growth.claim_reward(p,received,true)
	ck(got.ok and got.xp==115 and got.experience_draught.hero_pool==5 and p.wins==before.wins+1 and p[Dose.KEY].last_clock>=before[Dose.KEY].last_clock,"valid result commits exactly once, same other XP bonuses")
	put(Dose.LOCAL,{"duration_seconds":1})
	model=Dose.new();model.load_source(source,growth.initials);var old_time=int(Time.get_unix_time_from_system())-2;model.clock=func():return old_time
	p=profile();p.inventory["1100077"]=1
	if not ck(paid(p,"hero","1100077"),"explicit isolated older time fixture"):quit(3);return
	received=real_win(p,3126);before=p.duplicate(true)
	var plan=Dose.stage(p,received,source,growth.initials,true)
	ck(p==before and plan.get("ledger",{}).get("targets",{}).is_empty(),"expiry plan does not mutate before reward validation")
	got=growth.claim_reward(p,received,true)
	ck(got.ok and got.xp==110 and not got.has("experience_draught") and p[Dose.KEY].targets.is_empty(),"actual reward after expiry purges only paid state, no drug XP")
	print("EXPERIENCE_DRAUGHT_ATOMIC ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func source_variant(recipe):
	var dir_=DirAccess.create_temp("kx-xp-draught-source-");dir_.make_dir_recursive("ini/sdb_tsv");var tmp=dir_.get_current_dir()
	DirAccess.copy_absolute(source.path_join("version.dat"),tmp.path_join("version.dat"))
	DirAccess.copy_absolute(source.path_join("ini/PrescriptionType.ini"),tmp.path_join("ini/PrescriptionType.ini"))
	var raw=FileAccess.get_file_as_string(source.path_join("ini/sdb_tsv/ItemType.tsv"));var lines=[]
	for ln in raw.split("\n"):lines.append(ln.replace("经验加成100%","经验加成101%") if ln.begins_with("1100077\t") else ln)
	var dst=tmp.path_join("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(dst,FileAccess.WRITE);f.store_string("\n".join(lines));f.close()
	ck(recipe.load_local(tmp,"","").ok and recipe.recipes.size()==69 and not recipe.recipes.has("11604") and recipe.recipes.has("11805"),"wrong native fundamental row blocks exact four dependents only")
	f=FileAccess.open(dst,FileAccess.WRITE);f.store_string(raw);f.close()
	f=FileAccess.open(tmp.path_join("version.dat"),FileAccess.WRITE);f.store_string("5671");f.close()
	ck(recipe.load_local(tmp,"","").ok and recipe.recipes.size()==60 and not recipe.recipes.has("11601"),"other client version not silently interpreted")
func finish():
	if errors.is_empty() and not completed_relief:ck(false,"complete real relief path required")
	print("EXPERIENCE_DRAUGHT_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
