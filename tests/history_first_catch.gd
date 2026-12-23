extends "res://tests/ordinary_capture_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("HISTORY_FIRST_CATCH ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-revisit-qa-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/"),"isolated self-contained earned or previous private QA profile"):finish();return
	if not FileAccess.file_exists(SLOT):
		if not ck(await launch_new() and click("进入斗法") and await auto_win() and click("返回地图"),"earn actual first victory; no seeded money or XP"):finish();return
		if not ck(await reload_host(),"cold restart after earned first victory"):finish();return
	else:
		if not ck(await start_host(),"private replay of earlier real save"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(not ui.profile.has("capture") and int(ui.profile.gold)>=60 and int(ui.profile.wins)==1,"existing named hero and earned money, no previously present cage ledger"):finish();return
	var baseline=ui.profile.duplicate(true)
	if not ck(click("捕兽与出征") and click("行历") and ui.profile==baseline and FileAccess.get_file_as_bytes(SLOT)==raw,"whole first read-only ledger and profile preserved"):finish();return
	var pg=view(ui.body,"taming_requested")
	if not ck(click("捕兽演练") and click("开始演练") and click("安抚目标") and ui.profile==baseline and FileAccess.get_file_as_bytes(SLOT)==raw,"training preview and weaken still no save"):finish();return
	var quote=pg.system.capture_preview(ui.profile,pg.system.training_state(),"wild")
	if not ck(quote.ok and quote.chance_bp>0,"actual fee and eligibility before first attempt"):finish();return
	pg.system._rng.seed=roll(quote.chance_bp,true)
	var rng_before=pg.system._rng.state
	var prior=pg.system.training_state()
	ui.block_save=true
	var pressed=click("尝试捕捉")
	if not pressed:pressed=pg.btn_capture.is_visible_in_tree() and not pg.btn_capture.disabled;if pressed:pg.btn_capture.pressed.emit()
	ui.block_save=false
	if not ck(pressed and pg.response.code=="disk" and pg.system.training_state()==prior and rng_before==pg.system._rng.state and ui.profile==baseline and FileAccess.get_file_as_bytes(SLOT)==raw,"failed first capture leaves no ledger, cost, turn, RNG drift or rewritten slot"):finish();return
	pg.btn_capture.pressed.emit()
	var pet=pg.picked_cage
	if not ck(pg.response.code=="caught" and ui.profile.has("capture") and disk().profile.capture.cages.has(pet) and int(disk().profile.gold)==int(baseline.gold)-int(quote.fee),"same roll once creates cage and debits correctly via existing transaction"):finish();return
	var b=disk().profile.capture.cages[pet].pet.birth6
	if not ck(click("行历") and pg.journal_view.individuals.any(func(r):return r.key==pet and r.verified and r.uid==b.uid),"new true individual present in first history"):finish();return
	pg.select_tab(1);pg.picked_cage=pet;pg.pick_cage_card(pet)
	if not ck(click_access("放出") and click("查看储备 / 出征  →") and disk().profile.pets.has(pet) and disk().profile.pets[pet].birth6.uid==b.uid,"release unchanged born identity"):finish();return
	if not ck(pick_pet(pg,"pet1") and click("召回到储备"),"actual reserved summon toggled"):finish();return
	if pg.confirm_recall=="pet1":click("仍要召回")
	if not ck(pick_pet(pg,pet) and click("让它出征") and disk().profile.pets[pet].deployed,"actual deployment same individual persists"):finish();return
	if not ck(click("返回探索") and click("进入斗法"),"ordinary combat with new deployed monster"):finish();return
	var used=false
	for id in ["pet1","pet2"]:
		if ui.sim.units[id].source_pet_id==pet:used=true
	if not ck(used and await auto_win(),"true ordinary enemy group defeated with that identity"):finish();return
	var after=disk().profile
	ck(int(after.wins)==2 and int(after.gold)==int(baseline.gold)-int(quote.fee)+72 and int(after.pets[pet].xp)>0 and after.pets[pet].birth6.uid==b.uid,"battle XP and original currency kept; one real victory")
	if not ck(click("返回地图") and await reload_host() and ui.profile.pets[pet].deployed and ui.profile.pets[pet].birth6.uid==b.uid,"cold reopen keeps new cage and deployment from old profile"):finish();return
	measures={"wins":after.wins,"gold":after.gold,"pet_xp":after.pets[pet].xp,"pet":pet,"fee":quote.fee};finish()
