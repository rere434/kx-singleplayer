extends SceneTree
const Hatch=preload("res://game/egg_hatch.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Cap=preload("res://game/capture_system.gd")
const Sim=preload("res://game/battle_sim.gd")
const Relief=preload("res://game/pet_relief.gd")
var now=10000;var errors=[];var checks=0
func _initialize():call_deferred("run")
func ck(ok:bool,s:String):
	checks+=1;if not ok:errors.append(s)
func finish():
	print("EGG_TEAM_GUARD ",JSON.stringify({"passed":checks-errors.size(),"failed":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var h=OS.get_environment("HOME")
	if not h.get_file().begins_with("kx-egg-team-"):quit(2);return
	var book=Book.new();book.setup();var g=Growth.new().setup(book);g.load_birth_source(path,"");book.attach_egg_source(path,g.initials);book.pet_arts.load_local(path)
	var role=Role.new();role.load_local(path);var p=role.candidate(g,4,0,"核验").profile;p.gold=100
	var eggs=Hatch.new();eggs.setup(path,p,g.initials,func(_next):return {"ok":true},func():return now,book.egg_catalog)
	if not eggs.select_species("200110") or not eggs.buy(40,180).ok:ck(false,"actual fire egg source");finish();return
	now+=180
	if not eggs.claim().ok:ck(false,"actual fire egg claim");finish();return
	var cap=Cap.new();cap.egg_catalog=book.egg_catalog;cap.attach_profile(p,false)
	ck(cap.recall(p,"pet1").ok and cap.deploy(p,"hatched_1").ok,"proper current source allows actual new pet slot")
	var live=Sim.new().setup(book);live.start(p,1)
	ck(live.units.pet2.source_appearance=="monster_101" and live.units.pet2.source_pet_id=="hatched_1" and live.units.pet2.skills.is_empty(),"valid newly hatched fire identity, no inherited example spells")
	ck(Relief.checked_avatar(p,p.pets.hatched_1,null,book.egg_catalog)=="monster_101","real newly hatched fire also qualifies as reserve asset")
	var bad=p.duplicate(true);bad.pets.hatched_1.birth6.acquired.erase("egg_binding")
	var preserve=bad.pets.hatched_1.duplicate(true)
	var missing=Sim.new().setup(book);missing.start(bad,2)
	ck(not missing.units.has("pet2") and bad.pets.hatched_1==preserve,"stale deployed invalid source skipped without editing save")
	ck(Relief.checked_avatar(bad,bad.pets.hatched_1,null,book.egg_catalog)=="","invalid source cannot make a reserve avatar")
	var snap=missing.snapshot();snap.result="win";var xp=bad.pets.hatched_1.xp
	ck(g.claim_reward(bad,snap).ok and bad.pets.hatched_1.xp==xp,"safety test: absent invalid egg does not earn participation XP")
	var c=Cap.new();c.egg_catalog=book.egg_catalog;c.attach_profile(bad,false)
	ck(c.recall(bad,"hatched_1").ok and not c.deploy_preview(bad,"hatched_1").ok and not c.deploy(bad,"hatched_1").ok,"still may recall, cannot newly deploy unsupported egg")
	var missing_source=Book.new();missing_source.setup();missing_source.attach_egg_source(path+"/missing",g.initials)
	var lost=Sim.new().setup(missing_source);lost.start(p,3)
	ck(not lost.units.has("pet2"),"missing resource root: no invisible attacker even for otherwise valid egg")
	var none=p.duplicate(true)
	for pet in none.pets.values():pet.deployed=false
	var empty=Sim.new().setup(book);empty.start(none,4)
	ck(not empty.units.has("pet1") and not empty.units.has("pet2") and empty.units.has("hero1") and empty.units.has("enemy1"),"empty pet seats remain legitimate ordinary encounter")
	finish()
