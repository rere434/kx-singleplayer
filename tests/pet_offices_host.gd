extends "res://tests/trio_branch_host.gd"
const Office=preload("res://game/pet_offices.gd")
func done()->void:
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_OFFICES_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func page():
	return ui.body.find_child("PetOffices",true,false)
func run()->void:
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-offices-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated copy of previously genuine capture profile"):done();return
	var initial=disk().profile
	var key=""
	for k in initial.pets:
		if initial.pets[k].type_id=="200110" and initial.pets[k].get("origin")=="ordinary_local":key=k
	if not ck(initial.wins>=1 and initial.level>=25 and not key.is_empty() and initial.pets[key].level>=20 and not initial.has(Office.KEY),"actual prior wild hero level and legally captured/released firecloud"):done();return
	if not ck(await start_host(),"real cold source world"):done();return
	var service=ui.book.pet_offices
	if not ck(service.fresh() and service.rows.size()==23 and service.positions.size()==23 and service.invalid_rows==["104/401700/99"] and service.admitted.has("3") and service.admitted.has("7"),"real three source files, 23 original roles and one quarantined malformed row"):done();return
	var proj=service.candidate(ui.profile,"3",key)
	if not ck(not proj.is_empty() and proj.uid==initial.pets[key].birth6.uid and proj.stars==0 and service.candidate(ui.profile,"7",key).is_empty(),"source body and correct UID, wrong species refused"):done();return
	# Demonstrate exact source table thresholds independently without pretending high-star ownership.
	var cfg=Office.cfg()
	var rank=service.effect("3",{"type":"200110","stars":70},cfg)
	var later=service.effect("3",{"type":"200110","stars":91},cfg)
	var capped=service.effect("7",{"type":"401800","stars":100},cfg)
	var extended=cfg.duplicate();extended.power_extended_source=true
	ck(rank.mana_bp==1500 and later.mana_flat==1250 and capped.power==6 and service.effect("7",{"type":"401800","stars":100},extended).power==30,"raw percentage, documented configurable high interpretation and official cap vs explicit original extension")
	var dup=ui.profile.duplicate(true);dup.pets.duplicate_probe=dup.pets[key].duplicate(true)
	ck(service.candidate(dup,"3",key).is_empty(),"duplicate verified UID cannot be appointed")
	var wrong=ui.profile.duplicate(true);wrong.pets[key].level=19;ck(service.candidate(wrong,"3",key).is_empty(),"original GUI pet level gate")
	if not ck(click("进入斗法"),"actual unappointed ordinary source fight"):done();return
	var base=ui.sim.units.hero1.max_mp;var companion=ui.sim.units.hero2.max_mp
	if not ck(not ui.sim.units.hero1.has("local_pet_office") and base>0 and click("返回地图"),"actual owner base mana without any official and no unearned reward"):done();return
	if not ck(click("幻兽官职") and page()!=null,"actual original HUD office route"):done();return
	var pg=page();pg.role_buttons["3"].pressed.emit();await process_frame
	if not ck(pg.pick_buttons.has(key) and not pg.diagnostics.native_skin and pg.diagnostics.catalogue_rows==2387,"chosen actual UI, sample missing dedicated skin explicit, valid original 2387 rows"):done();return
	var bytes_=FileAccess.get_file_as_bytes(SLOT);pg.pick_buttons[key].pressed.emit();pg.cancel.pressed.emit()
	if not ck(FileAccess.get_file_as_bytes(SLOT)==bytes_ and not ui.profile.has(Office.KEY),"actual cancellation no award/write"):done();return
	pg.pick_buttons[key].pressed.emit();var lock=ProjectSettings.globalize_path(SLOT)+".writing";DirAccess.make_dir_absolute(lock);pg.confirm.pressed.emit();DirAccess.remove_absolute(lock)
	if not ck(FileAccess.get_file_as_bytes(SLOT)==bytes_ and not ui.profile.has(Office.KEY),"actual appointment store failure leaves original untouched"):done();return
	pg.pick_buttons[key].pressed.emit();pg.confirm.pressed.emit()
	var record=disk().profile.get(Office.KEY,{}).get("roles",{}).get("3",{})
	if not ck(record.get("uid")==proj.uid and disk().profile.wins==initial.wins and disk().profile.gold==initial.gold and disk().profile.pets==initial.pets,"real appointment writes only existing role association preserving pets and currency"):done();return
	if not ck(click("返回地图") and await reload_host() and click("进入斗法"),"cold actual role association enters source ordinary battle"):done();return
	var expected=roundi(float(base)*.005)
	var actual=int(ui.sim.units.hero1.max_mp)-int(base)
	if not ck(actual==expected and actual>0 and ui.sim.units.hero2.max_mp==companion and ui.sim.units.hero1.local_pet_office.parts[0].uid==proj.uid,"actual owner max mana matches source 0.5% and same UID, companion unchanged"):done();return
	var before_wins=int(ui.profile.wins);var before_gold=int(ui.profile.gold)
	if not ck(click("自动 / 手动"),"normal actual owner battle auto"):done();return
	var deadline=Time.get_ticks_msec()+80000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		ui.auto_t.timeout.emit();await process_frame
	if not ck(ui.sim.result=="win" and int(ui.profile.wins)==before_wins+1 and int(ui.profile.gold)>before_gold,"actual win one normal reward and officer stays"):done();return
	if not ck(click("返回地图") and click("幻兽官职"),"return to actual officer UI"):done();return
	pg=page();pg.remove_buttons["3"].pressed.emit();var old=FileAccess.get_file_as_bytes(SLOT);pg.cancel.pressed.emit()
	if not ck(old==FileAccess.get_file_as_bytes(SLOT),"real revocation requires confirmation"):done();return
	pg.remove_buttons["3"].pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile[Office.KEY].roles.is_empty() and disk().profile.pets.has(key),"real revoke with no pet loss"):done();return
	if not ck(click("返回地图") and await reload_host() and click("进入斗法") and not ui.sim.units.hero1.has("local_pet_office"),"cold revoke removes bonus, no stale buff"):done();return
	evidence={"actual_mana_before":base,"actual_mana_delta":actual,"actual_companion_unchanged":companion,"true_growth_win":before_wins+1,"individual_uid_verified":true,"original_roles":23,"parsed_rows":2387,"quarantined":1,"gui_entries":23,"high_star_arithmetic_not_ownership":true}
	done()
