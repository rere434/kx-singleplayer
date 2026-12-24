extends "res://tests/local_home_host.gd"
const Family=preload("res://game/family_incubator.gd")
const Guard=preload("res://game/mature_egg_custody.gd")
var source_slot="";var sha="";var stage="boot"
func finish():
	if stage!="complete" and failures.is_empty():failures.append("early or incomplete host return")
	if is_instance_valid(ui):ui.free();ui=null
	print("MATURE_CUSTODY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"stage":stage,"actual":measures,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func open_real_seed()->bool:
	var home=OS.get_environment("HOME");for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):source_slot=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-mature-custody-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(source_slot),"private single-role read-only input"):return false
	var old=JSON.parse_string(FileAccess.get_file_as_string(source_slot)).profile
	if not ck(old.pets.size()==23 and old.get(House.KEY,{}).get("buildings",{}).get("400")==1 and old.get(Family.KEY,{}).get("slots",{}).size()==8 and old.get("local_pet_offices",{}).get("roles",{}).has("130") and old.get("local_spirit_shop",{}).get("balance")==14,"real M68 paid/housed role, 23 roster / 8 paid bays / one chef"):return false
	sha=FileAccess.get_sha256(source_slot)
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(source_slot));f.close()
	f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150}));f.close()
	f=FileAccess.open(preload("res://game/immortal_vessel.gd").LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100}));f.close()
	home_opts({"registration_level":1,"gold_divisor":100000,"build_time_divisor":144000});return true
func family_ui():
	if not click("捕兽与出征") or not click("孵化所"):return null
	var pg=view(ui.body,"taming_requested")
	if not pg or pg.hatch_panel==null:return null
	var b=pg.hatch_panel.find_child("FamilyHatchOpen",true,false)
	if not is_instance_valid(b) or b.disabled:return null
	b.pressed.emit();await process_frame;return pg.hatch_panel.family_popup
func leave_family(w)->bool:
	w.queue_free();await process_frame
	return click("返回探索")
func blocked(w,p,j,expected:String)->bool:
	var before=p.duplicate(true);var r=w.hub.collect(p,"海洋系:2",j.id,j.pet.birth6.uid)
	var kept=Trial.same_data(p,before);var valid=not r.ok and (expected.is_empty() or str(r.message).contains(expected)) and kept
	if not valid:printerr("REJECT_PROBE ",JSON.stringify({"actual":r.get("message"),"expected":expected,"unchanged":kept}))
	return valid
func run():
	root.size=Vector2i(1280,810)
	if not open_real_seed() or not ck(await start_host(),"true slot -> map"):finish();return
	var w=await family_ui()
	if not ck(w!=null and w.hub.state(ui.profile).slots.size()==8,"normal original family kiosk open"):finish();return
	w.tabs["海洋系"].pressed.emit();var old=disk().profile;var d=w.hub.state(ui.profile);var first=d.slots["海洋系:2"];var next=d.slots["海洋系:3"];var id1=first.id;var id2=next.id;var u1=first.pet.birth6.uid;var u2=next.pet.birth6.uid
	stage="negative disposable probes"
	var candidate=old.duplicate(true);candidate[House.KEY].pets["other-reserve"]=first.pet.duplicate(true)
	if not ck(blocked(w,candidate,first,"房屋幻兽仓库"),"same real UID elsewhere, distinct key, denied without repair"):finish();return
	candidate=old.duplicate(true);candidate[House.KEY].pets[id1]=old.pets["hatched_21"].duplicate(true)
	if not ck(blocked(w,candidate,first,"房屋幻兽仓库"),"same key, different healthy real individual in house, denied"):finish();return
	candidate=old.duplicate(true);candidate.capture.cages["other-cage"]={"pet":first.pet.duplicate(true)}
	if not ck(blocked(w,candidate,first,"捕兽笼"),"cage colliding on UID, not key, denied"):finish();return
	candidate=old.duplicate(true);candidate.egg_hatch.job={"id":"other-job","pet":first.pet.duplicate(true)}
	if not ck(blocked(w,candidate,first,""),"incomplete legacy job stops the family transaction independently"):finish();return
	var old_other=Guard.conflict(candidate,id1,u1,"family","海洋系:2")
	if not ck(old_other.contains("旧单枚孵化位"),"other single incubator owns same individual: "+old_other):finish();return
	if not ck(Guard.conflict(old,"other-single",u1,"single").contains("其他批量孵化格"),"opposite direction: single claim detects family-grid occupant"):finish();return
	candidate=old.duplicate(true);candidate[House.KEY].pets="invalid"
	if not ck(not Guard.conflict(candidate,id1,u1,"family","海洋系:2").is_empty() and FileAccess.get_sha256(source_slot)==sha,"unreadable custody not treated as free"):finish();return
	for field in [[House.KEY,"pets"],["capture","cages"],[Family.KEY,"slots"],["egg_hatch","job"]]:
		candidate=old.duplicate(true);candidate[field[0]].erase(field[1])
		if not ck(Guard.conflict(candidate,id1,u1,"family","海洋系:2")==Guard.BAD,"incomplete present ownership ledger: "+field[0]):finish();return
	stage="fill"
	w.pick_cell(2);w.claim.pressed.emit();await process_frame
	var full=disk().profile
	if not ck(full.pets.size()==24 and full.pets[id1].birth6.uid==u1 and not full[Family.KEY].slots.has("海洋系:2") and full[Family.KEY].slots.size()==7 and full.gold==old.gold,"normal 23->24; same actual mature UID; other eggs kept"):finish();return
	w.pick_cell(3);var capsha=FileAccess.get_sha256(SLOT);w.claim.pressed.emit();await process_frame
	if not ck(w.msg.text.contains("24/24") and w.msg.text.contains("仓库") and w.msg.text.contains("不重新孵化") and FileAccess.get_sha256(SLOT)==capsha and disk().profile[Family.KEY].slots["海洋系:3"].pet.birth6.uid==u2,"full refusal: actionable instruction, exact second paid egg still in same bay; unchanged disk"):finish();return
	if not ck(await leave_family(w) and await reload_host(),"full state and unchanged paid egg survive cold boot"):finish();return
	stage="make room";var h=await home_host();h.tabs.current_tab=2;await process_frame
	if not ck(option(h.pet_in_select,"hatched_21") and not h.pet_in.disabled,"choose a genuine non-officer reserve in actual house"):finish();return
	h.pet_in.pressed.emit();await process_frame
	if not ck(ui.profile.pets.size()==23 and ui.profile[House.KEY].pets["hatched_21"].birth6.uid==old.pets["hatched_21"].birth6.uid,"real solitary free slot gained; pet remains stored"):finish();return
	h.close();await process_frame;w=await family_ui()
	if not ck(w!=null,"return to same incubator"):finish();return
	w.tabs["海洋系"].pressed.emit();w.pick_cell(3);w.claim.pressed.emit();await process_frame
	var after=disk().profile
	if not ck(after.pets.size()==24 and after.pets[id2].birth6.uid==u2 and after[Family.KEY].slots.size()==6 and not after[Family.KEY].slots.has("海洋系:3") and after.gold==old.gold and after.local_spirit_shop==old.local_spirit_shop and after.local_pet_offices==old.local_pet_offices,"freed one place, claimed the SAME second UID, no second charge or officer changes"):finish();return
	var no_repeat=FileAccess.get_sha256(SLOT);w.claim.pressed.emit();await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==no_repeat,"empty second bay cannot grant a second copy"):finish();return
	if not ck(await leave_family(w) and await reload_host(),"second cold restart with both real acquired individuals"):finish();return
	h=await home_host();h.tabs.current_tab=2;await process_frame
	if not ck(option(h.pet_out_select,"hatched_21"),"stored reserve still exists after full-roster claim"):finish();return
	var stable=FileAccess.get_sha256(SLOT);if not h.pet_out.disabled:h.pet_out.pressed.emit()
	await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==stable and ui.profile[House.KEY].pets.has("hatched_21") and not ui.profile.pets.has("hatched_21") and ui.profile.pets[id2].birth6.uid==u2 and FileAccess.get_sha256(source_slot)==sha,"no room for house withdrawal: held reserve not discarded or duplicated; source untouched"):finish();return
	stage="complete";measures={"first_uid":u1,"second_uid":u2,"roster":[23,24,23,24],"family_bays":[8,7,6],"still_stored_uid":ui.profile[House.KEY].pets["hatched_21"].birth6.uid,"currency_unchanged":after.gold};finish()
