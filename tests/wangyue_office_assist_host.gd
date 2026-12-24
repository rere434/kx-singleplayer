extends "res://tests/god_power_host.gd"
const W=preload("res://game/wangyue_office_assist.gd")
const O=preload("res://game/pet_offices.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("WANGYUE_ACTUAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func page():return ui.body.find_child("PetOffices",true,false)
func select_roster(pg,key:String)->bool:
	for i in pg.pet_picker.item_count:
		if str(pg.pet_picker.get_item_metadata(i))==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);return true
	return false
func change_main(old_key:String,new_key:String)->bool:
	if not click("捕兽与出征"):return false
	var pg=null
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_signal("taming_requested"):pg=n;break
	if pg==null:return false
	pg.select_tab(2)
	return select_roster(pg,old_key) and click("召回到储备") and select_roster(pg,new_key) and click("让它出征") and click("返回探索")
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m57-shadow-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated copy of actual purchased 500052 adventure"):finish();return
	# Isolated public XP threshold only. Do not set any saved level, star,
	# skill, birth or authoritative award. One real victory grows this pet.
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"original source cold host"):finish();return
	var initial=disk().profile;var old=initial.pets.starter;var uid=old.birth6.uid
	result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(initial.created_role.school_id==5 and initial.wins>0 and initial.level>=30 and old.type_id==W.SPECIES and old.total_stars==0 and initial.martial_lessons.known.has(W.SKILL) and not initial.get(O.KEY,{}).get("roles",{}).has(W.ID),"actual matching native owner and previously paid source skill"):finish();return
	var svc=ui.book.pet_offices
	var distinct="--distinct-real-main" in OS.get_cmdline_user_args();var main_uid=uid
	if distinct:
		var other=initial.pets.get("captured_1",{})
		if not ck(other.get("type_id")=="200110" and other.get("deployed")==true and not old.deployed and other.get("origin")=="ordinary_local" and change_main("captured_1","starter"),"real wild-caught firecloud retained, native pet trains first through original roster buttons"):finish();return
		main_uid=other.birth6.uid
	if old.level<25:
		if not ck(svc.candidate(ui.profile,W.ID,"starter").is_empty(),"original 25-level gate rejects real pet"):finish();return
		if not ck(click("进入斗法") and await yuan_turn(),"actual growth battle"):finish();return
		var s=ui.sim;var cast=await actual_cmd(W.SKILL,s.targets(W.SKILL)[0])
		if not ck(cast.ok and cast.events.any(func(e):return e.kind=="cast" and e.skill==W.SKILL and not e.has("shadow_office")),"actual learned attack without an office"):finish();return
		if not ck(await real_finish() and click("返回地图"),"actual win for original eligible pet"):finish();return
	var grown=disk().profile
	if not ck(grown.wins>initial.wins and grown.pets.starter.level>=25 and grown.pets.starter.birth6.uid==uid and grown.pets.starter.total_stars==0,"real XP level gate, same 0-star pet and UID"):finish();return
	result_log.growth={"winsBefore":initial.wins,"winsAfter":grown.wins,"levelBefore":old.level,"levelAfter":grown.pets.starter.level,"stars":grown.pets.starter.total_stars}
	if not ck(click("幻兽官职") and page()!=null,"original office UI"):finish();return
	var pg=page();pg.role_buttons[W.ID].pressed.emit();await process_frame
	if not ck(pg.pick_buttons.has("starter") and not svc.candidate(ui.profile,W.ID,"starter").is_empty(),"actual Feitian candidate"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.pick_buttons.starter.pressed.emit();pg.cancel.pressed.emit()
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel no write"):finish();return
	pg.pick_buttons.starter.pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile[O.KEY].roles[W.ID].uid==uid and disk().profile.pets==grown.pets and disk().profile.gold==grown.gold,"appointment only writes exact association"):finish();return
	if not ck(click("返回地图"),"return from appointment"):finish();return
	if distinct and not ck(change_main("starter","captured_1") and not ui.profile.pets.starter.deployed and ui.profile[O.KEY].roles[W.ID].uid==uid and ui.profile.pets.captured_1.birth6.uid==main_uid,"serving Feitian in roster, separate genuinely captured active main"):finish();return
	if not ck(await reload_host() and click("进入斗法") and await yuan_turn(),"cold actual appointed battle"):finish();return
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1;var mp=u.mp;var pm=pet.mp
	var r=await actual_cmd(W.SKILL,s.targets(W.SKILL)[0])
	var casts=r.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==W.SKILL)
	if not ck(r.ok and casts.size()==1 and mp-u.mp==18 and pet.mp==pm,"actual two-body skill payment"):finish();return
	var proof=casts[0].get("shadow_office",{})
	if not ck(proof.get("uid")==uid and proof.stars==0 and proof.bp==0 and casts[0].main_pet_uid==main_uid and proof.hits.size()==2 and proof.hits.all(func(x):return x.base==x.boosted),"same actual office receipt, 0 stars do not add damage"):finish();return
	result_log.actual_zero=proof;result_log.actual_main={"uid":casts[0].main_pet_uid,"source":pet.source_appearance,"body_present":ui.stage.loaded.get("pet1",false),"distinct":distinct}
	if not ck(await real_finish() and click("返回地图"),"actual appointed victory"):finish();return
	grade_save("m57-actual-appointed-zero");result_log.appointed_save=FileAccess.get_sha256(SLOT)
	if not ck(click("幻兽官职"),"actual return to office"):finish();return
	pg=page();pg.remove_buttons[W.ID].pressed.emit();pg.confirm.pressed.emit()
	if not ck(not disk().profile[O.KEY].roles.has(W.ID) and disk().profile.pets.starter.birth6.uid==uid and click("返回地图") and await reload_host(),"confirmed revoke and cold identity intact"):finish();return
	if not ck(click("进入斗法") and not ui.sim.units.hero1.get("local_pet_office",{}).get("parts",[]).any(func(x):return x.role==W.ID),"actual revoked battle no stale bonus"):finish();return
	result_log.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"same_uid":true,"actual_star_20":false,"xp_threshold_only":1}
	finish()
