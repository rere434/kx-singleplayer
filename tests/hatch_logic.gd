extends SceneTree
const Hatch=preload("res://game/egg_hatch.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Cap=preload("res://game/capture_system.gd")
var checks=0;var failures=[];var clock=10000;var writes=0;var saved={};var write_ok=true;var src=""
func _initialize():call_deferred("go")
func ck(ok:bool,msg:String)->bool:
	checks+=1;if not ok:failures.append(msg)
	return ok
func persist(p:Dictionary)->Dictionary:
	writes+=1;if write_ok:saved=p.duplicate(true)
	return {"ok":write_ok}
func finish():
	print("HATCH_LOGIC ",JSON.stringify({"passed":checks-failures.size(),"failed":failures}));quit(0 if failures.is_empty() else 1)
func go():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var house=OS.get_environment("HOME")
	if not ck(house.get_file().begins_with("kx-hatch-") and ProjectSettings.globalize_path("user://").begins_with(house+"/"),"isolated user data"):finish();return
	var book=Book.new();book.setup();var g=Growth.new().setup(book);g.load_birth_source(src,"");var r=Role.new();r.load_local(src)
	var p=r.candidate(g,4,0,"初孵").profile;p.gold=100
	var h=Hatch.new()
	if not ck(h.setup(src,p,g.initials,persist,func():return clock), "verified exact three tables plus actual eudemon and appearance: "+h.error):finish();return
	ck(h.evidence.species=="100110" and h.evidence.item=="10100110" and h.evidence.avatar=="monster_400","precise bridging incompatible number ranges")
	ck(h.quote().price==40 and h.quote().seconds==180,"production defaults are explicitly local")
	var start=p.duplicate(true)
	ck(not h.buy(41,180).ok and p==start and writes==0,"quote cannot change silently")
	write_ok=false;ck(not h.buy(40,180).ok and p==start and writes==1,"failed purchase persistence does not spend money or create egg")
	write_ok=true
	if not ck(h.buy(40,180).ok and int(p.gold)==60 and saved==p and writes==2,"atomically purchase and start hatch once"):finish();return
	var j=h.job();var born=j.pet.birth6.duplicate(true)
	var legacy=p.duplicate(true);legacy.egg_hatch.job.pet.birth6.acquired.erase("egg_binding")
	var legacy_s=Hatch.new();ck(legacy_s.setup(src,legacy,g.initials,func(_p):return {"ok":true},func():return int(j.due)) and legacy_s.job().fingerprint==j.fingerprint and legacy_s.job().pet.birth6.uid==born.uid,"actual M20-shaped pending job preserved")
	ck(legacy_s.claim().ok and legacy.pets.hatched_1.birth6.uid==born.uid and not legacy.pets.hatched_1.birth6.acquired.has("egg_binding") and not legacy_s.index.combat_pet(legacy.pets.hatched_1).is_empty(),"legacy pending egg claims with no birth reroll and can fight")
	ck(j.started==clock and j.due==clock+180 and h.remaining()==180 and born.acquired.egg_item_id=="10100110" and born.acquired.receipt=="egg:hatched_1","fixed source clock + birth once")
	ck(not h.buy(40,180).ok and not h.claim().ok and writes==2,"not two buys, no early claim")
	clock=9999;ck(h.remaining()==181 and not h.claim().ok,"rollback does not grant early")
	clock=10179
	var cold=JSON.parse_string(JSON.stringify(saved));var cold_h=Hatch.new()
	ck(cold_h.setup(src,cold,g.initials,persist,func():return clock) and cold_h.remaining()==1 and not cold_h.claim().ok and writes==2,"true serialized cold restart preserves same job and does not debit")
	ck(cold_h.job().pet.birth6==JSON.parse_string(JSON.stringify(born)), "same six birth values and provenance")
	clock+=1
	var bad=cold.duplicate(true);bad.egg_hatch.job.pet.type_id="100300";var x=Hatch.new()
	ck(not x.setup(src,bad,g.initials,persist,func():return clock) and not x.claim().ok and writes==2,"wrong species can't get a different egg")
	var wrong=Hatch.new();ck(not wrong.setup(src+"/missing",cold,g.initials,persist,func():return clock) and not wrong.claim().ok,"wrong resource root blocks claim without editing job")
	var cap=Cap.new();var full=cold.duplicate(true)
	while full.pets.size()<int(cap.cfg.local.pet_capacity):full.pets["test_reserve_"+str(full.pets.size())]=cold.pets.values()[0].duplicate(true)
	var ff=Hatch.new();ff.setup(src,full,g.initials,persist,func():return clock)
	ck(ff.can_claim().code=="full" and not ff.claim().ok and not ff.job().is_empty() and writes==2,"full reserve preserves ready egg")
	write_ok=false
	ck(cold_h.can_claim().ok and not cold_h.claim().ok and cold.egg_hatch.job.pet.birth6==JSON.parse_string(JSON.stringify(born)) and writes==3 and not cold.pets.has("hatched_1"),"failed claim never loses ready egg, birth record or duplicates reserve")
	write_ok=true
	if not ck(cold_h.claim().ok and cold.egg_hatch.job.is_empty() and cold.pets.hatched_1.birth6==JSON.parse_string(JSON.stringify(born)) and not cold.pets.hatched_1.deployed and writes==4,"claim persisted same actual individual and empty slot"):finish();return
	ck(not cold_h.claim().ok and writes==4 and saved==cold and g.initials.inspect(cold.pets.hatched_1).ok,"repeated claims do nothing")
	var journal=preload("res://game/pet_journal.gd");var history=journal.project(cold,g.initials)
	ck(history.intact and history.seen.is_empty() and history.individuals.any(func(r):return r.key=="hatched_1" and r.acq.get("egg_item")=="10100110" and journal.route_text(r).contains("非野捕")),"atomic distinct egg receipt in real history not falsely a wild sighting")
	ck(not preload("res://game/taming_contracts.gd").battle_pet(cold.pets.hatched_1).is_empty(),"hatched actual appearance and compatible battle skill link")
	ck(cold_h.buy(40,180).ok and cold_h.job().id=="hatched_2" and cold_h.job().pet.birth6.uid!=cold.pets.hatched_1.birth6.uid,"new purchase gets a new durable identity")
	var chief=Hatch.new();var p2=r.candidate(g,4,0,"石岭").profile;p2.gold=100
	ck(chief.setup(src,p2,g.initials,persist,func():return clock) and chief.select_species("401800") and chief.evidence.item=="10401800","second actual ordinary pet candidate precise ID and seven motions")
	var before2=p2.duplicate(true);ck(not chief.buy(40,180,"100110").ok and p2==before2,"stale selected-species quote rejected atomically")
	var policy_file=FileAccess.open(Hatch.OVER,FileAccess.WRITE);policy_file.store_string(JSON.stringify({"allowed_species":["100110"]}));policy_file.close()
	chief.rescan();chief.select_species("401800");ck(not chief.quote().ok and p2==before2 and not chief.index.auto_verified,"legacy explicit local allow list gates new purchase")
	ck(not chief.select_species("100200") and not chief.quote().ok and p2==before2,"absent model never invents replacement or purchase")
	policy_file=FileAccess.open(Hatch.OVER,FileAccess.WRITE);policy_file.store_string(JSON.stringify({"allowed_species":["401800"]}));policy_file.close()
	chief.rescan();chief.select_species("401800");ck(chief.buy(40,180).ok,"actual second species job")
	clock+=180
	var proper=chief.job().pet.duplicate(true);ck(chief.claim().ok and not chief.index.combat_pet(p2.pets.hatched_1).is_empty(),"second source binding accepted")
	proper.birth6.acquired.erase("egg_binding")
	ck(not Hatch.valid_pet(proper,"hatched_1") and chief.index.combat_pet(proper).is_empty(),"non-legacy missing binding cannot claim/fight")
	ck(not Hatch.valid_cfg({"enabled":true}) and Hatch.valid_cfg(Hatch.rules()),"strict configuration schema")
	finish()
