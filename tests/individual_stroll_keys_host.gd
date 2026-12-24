extends "res://tests/field_action_keys_host.gd"
const PetKey=preload("res://game/individual_stroll_shortcut.gd")
const Bank=preload("res://game/city_pet_keeper.gd")
var id="captured_1";var other="captured_2";var uid="";var uid2="";var s;var initial={};var stage=""
func finish():
	if is_instance_valid(ui):ui.free()
	print("INDIVIDUAL_STROLL_KEYS ",JSON.stringify({"passed":passed,"stage":stage,"failures":failures,"first_uid":uid,"same_species_second_uid":uid2,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() and stage=="complete" else 1)
func ctx():
	get_context();s=hud.get_node("StrollControl")
func bind_current(slot:int)->bool:
	choose(slot,b.PET_OPTION)
	var i=b.choice.selected
	if i<0 or b.choice.is_item_disabled(i) or b.choice.get_item_metadata(i).get("uid")!=s.birth_uid:return false
	b.apply.pressed.emit();if b.pending.is_empty():return false
	b.apply.pressed.emit();b.cancel.pressed.emit();return Keys.state(ui.profile).slots.get(str(slot),{}).get("uid")==s.birth_uid
func bank():
	if not click("幻兽与装备") or not click("公共幻兽仓库"):return null
	return ui.body.get_node_or_null("CityPetKeeper")
func transfer(g,op:String)->bool:
	var btn=g.store_buttons.get(id) if op=="deposit" else g.take_buttons.get(id)
	if not is_instance_valid(btn) or btn.disabled:return false
	btn.pressed.emit();if not g.confirm.visible:return false
	g.confirm.confirmed.emit();g.confirm.hide();return ui.profile.pets.has(id)==(op=="withdraw")
func back_from_bank(g)->bool:
	g.go_back.pressed.emit();if not click("返回探索"):return false
	ctx();return true
func press_key():
	keypress(4)
func run():
	root.size=Vector2i(1280,760);var hh=OS.get_environment("HOME");stage="source"
	if not ck(hh.get_file().begins_with("kx-stroll-keys-") and ProjectSettings.globalize_path(SLOT).begins_with(hh+"/") and FileAccess.file_exists(SLOT),"copy of genuine seed, not playable user's original"):finish();return
	if not ck(await start_host(),"fresh Godot loads actual named character and original local map"):finish();return
	ctx();initial=ui.profile.duplicate(true)
	if not ck(initial.get("pets",{}).has(id) and initial.pets.has(other) and initial.pets[id].type_id=="100110" and initial.pets[id].name==initial.pets[other].name and initial.wins==16 and initial.gold==271,"actual earlier two different captured sea lions and unchanged battle reward ledger"):finish();return
	uid=initial.pets[id].birth6.uid;uid2=initial.pets[other].birth6.uid
	if not ck(uid!=uid2 and uid!="" and ui.growth.initials.inspect(initial.pets[id]).ok and ui.growth.initials.inspect(initial.pets[other]).ok,"both original 5670 born individuals verified"):finish();return
	if "--bound-cold" in OS.get_cmdline_user_args():
		stage="cold";var d=Keys.state(ui.profile);var sh=FileAccess.get_sha256(SLOT)
		if not ck(d.ok and d.slots.get("4",{}).get("uid")==uid and s.selected=="","cold key remembers exact pet without summoning on load"):finish();return
		press_key();if not ck(s.selected==id and s.birth_uid==uid and s.actor.unit_id=="monster_400","cold key spawns exact native individual"):finish();return
		press_key();if not ck(s.selected=="" and FileAccess.get_sha256(SLOT)==sh,"cold key recalls without file or formation changes"):finish();return
		stage="complete";finish();return
	stage="select"
	b.launch.pressed.emit();var ix=b.choice.get_item_index(b.PET_OPTION)
	if not ck(ix>=0 and b.choice.is_item_disabled(ix),"unbound is not a license to assign any species or pet name"):finish();return
	b.cancel.pressed.emit();s.button.pressed.emit()
	var keys=s.choices.keys();var menu_no=-1
	for k in keys:if s.choices[k]==id:menu_no=k
	if not ck(menu_no>=0 and not s.menu.is_item_disabled(s.menu.get_item_index(menu_no)),"original stalk control offers specifically first owned sea lion"):finish();return
	s.menu.hide();s.menu.id_pressed.emit(menu_no)
	if not ck(s.birth_uid==uid and s.actor.unit_id=="monster_400" and s.actor.has_source_action(110),"real body idle and native walk for this animal before binding"):finish();return
	if not ck(bind_current(4),"bind to original F4 and persist exact UID not a species"):finish();return
	var ref=Keys.state(disk().profile).slots["4"]
	if not ck(ref.id==id and ref.uid==uid and ref.species=="100110" and ref.seat=="reserve" and int(disk().profile[Keys.KEY].v)==2,"versioned reference includes real key, species, birth UID, prior role"):finish();return
	var persistent=ProjectSettings.globalize_path(SLOT);var hf=FileAccess.open("user://bound-reference.json",FileAccess.WRITE);hf.store_buffer(FileAccess.get_file_as_bytes(SLOT));hf.close()
	print("COLD_STROLL_REF ",persistent.get_base_dir()+"/bound-reference.json")
	var sh=FileAccess.get_sha256(SLOT);press_key()
	if not ck(s.selected=="" and not is_instance_valid(s.actor),"F4 recalls exact current pet"):finish();return
	press_key();if not ck(s.selected==id and s.birth_uid==uid and FileAccess.get_sha256(SLOT)==sh,"F4 returns exact first sea lion, no new pet/save/reward"):finish();return
	s.rest();s.choose(other);press_key()
	if not ck(s.birth_uid==uid2 and s.selected==other and hud.log_text.contains("另一只"),"does not recall/replace other same-name sea lion"):finish();return
	s.rest();stage="bank"
	var fh=FileAccess.open(Bank.OVER,FileAccess.WRITE);fh.store_string('{"allow_offsite_test_counter":true}');fh.close()
	var box=bank()
	if not ck(box!=null and transfer(box,"deposit") and ui.profile[Bank.KEY].pets[id].birth6.uid==uid and ui.profile.pets[other].birth6.uid==uid2,"actual checked opt-in city-keeper transaction stores only first UID"):finish();return
	if not ck(back_from_bank(box),"back from actual desk"):finish();return
	sh=FileAccess.get_sha256(SLOT);press_key()
	if not ck(s.selected=="" and FileAccess.get_sha256(SLOT)==sh and hud.log_text.contains("不在随身") and ui.profile.pets.has(other),"stored original cannot summon its same-name sibling; preference not erased"):finish();return
	box=bank()
	if not ck(box!=null and transfer(box,"withdraw") and back_from_bank(box),"actual keeper returns same specimen"):finish();return
	press_key();if not ck(s.birth_uid==uid and s.actor.unit_id=="monster_400","same reference resumes only after original is back"):finish();return
	s.rest();stage="formation"
	if not ck(click("捕兽与出征"),"real roster page"):finish();return
	var cp=page();cp.select_tab(2)
	if not ck(pick_pet(cp,id) and not cp.btn_deploy.disabled,"same reserve pet can be genuinely deployed"):finish();return
	cp.btn_deploy.pressed.emit()
	if not ck(ui.profile.pets[id].deployed and click("返回探索"),"standard session saved genuine deploy change"):finish();return
	ctx();sh=FileAccess.get_sha256(SLOT);press_key()
	if not ck(s.selected=="" and hud.log_text.contains("出征") and FileAccess.get_sha256(SLOT)==sh and ui.profile.pets[id].deployed,"shortcut cannot silently recall combat pet or alter formation"):finish();return
	if not ck(click("捕兽与出征"),"return to original roster"):finish();return
	cp=page();cp.select_tab(2);pick_pet(cp,id);cp.btn_recall.pressed.emit()
	if not ck(not ui.profile.pets[id].deployed and click("返回探索"),"explicit player recall returns reserve role"):finish();return
	ctx();press_key()
	if not ck(s.birth_uid==uid and ui.profile.pets[other].birth6.uid==uid2 and ui.profile.gold==initial.gold and ui.profile.wins==initial.wins and ui.profile.pets[id].xp==initial.pets[id].xp,"resume original UID, no reward, experience or ownership crossed"):finish();return
	stage="complete";finish()
