extends "res://tests/school_support_host.gd"
const Soul=preload("res://game/shura_souls.gd")
const Office=preload("res://game/pet_offices.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SHURA_SOULS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func office_page():return ui.body.find_child("PetOffices",true,false)
func genuine_win()->Dictionary:
	if not click("进入斗法") or not click("自动 / 手动"):return {}
	var until=Time.get_ticks_msec()+120000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		if not ui.battle_presentation_blocked():ui.advance_auto()
		await process_frame
	if ui.sim.result!="win":return {}
	var out=ui.sim.snapshot()
	if not click("返回地图"):return {}
	return out
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate()
	root.add_child(ui)
	var until=Time.get_ticks_msec()+240000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:
		printerr("SOUL_HOST_COLD_FAIL ",JSON.stringify({"source_ok":ui.scan_result.get("ok",false),"stage":ui.scan_job.progress().stage if ui.scanning!=null else "done","slot_locked":ui.block_save}));return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	var resume="--resume-earned-appointment" in OS.get_cmdline_user_args()
	if not ck(h.get_file().begins_with("kx-shura-souls-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"isolated genuine slot mode"):done();return
	var uid=""
	var page
	var stable:PackedByteArray
	if resume:
		if not ck(await start_host(),"actual source cold resume"):done();return
		var old=disk().profile
		var native=old.get("pets",{}).get("starter",{})
		uid=str(native.get("birth6",{}).get("uid",""))
		if not ck(int(old.wins)==2 and int(old.gold)==144 and native.get("type_id")=="301800" and old.get(Office.KEY,{}).get("roles",{}).get("113",{}).get("uid")==uid and uid!="" and not old.has(Soul.KEY),"actual previously earned two-wins appointed slot, no new grants"):done();return
	else:
		var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":2,"pet_level_xp":1}');f.close()
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+240000
		while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
		if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original source startup"):done();return
		var frm=form(ui.body);frm.school_buttons[3].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="收魂真修";frm.name_input.text_changed.emit("收魂真修")
		if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual native Shura starter"):done();return
		for i in range(2):
			var won=await genuine_win()
			if not ck(won.get("result")=="win" and int(disk().profile.wins)==i+1 and not disk().profile.has(Soul.KEY),"actual ordinary win without assigned soul officer "+str(i+1)):done();return
		var p=disk().profile;uid=p.pets.starter.birth6.uid
		if not ck(p.level>=30 and p.pets.starter.level>=25 and p.pets.starter.total_stars==0 and p.pets.starter.type_id=="301800","legitimate native starter earned qualifications (local XP threshold only softened)"):done();return
		if not ck(click("幻兽官职") and office_page()!=null,"actual officer UI"):done();return
		page=office_page();page.role_buttons["113"].pressed.emit()
		if not ck(page.pick_buttons.has("starter"),"genuine same original starter eligible for Shura office"):done();return
		stable=FileAccess.get_file_as_bytes(SLOT);page.pick_buttons.starter.pressed.emit();page.cancel.pressed.emit()
		ck(FileAccess.get_file_as_bytes(SLOT)==stable,"cancel actual appointment no write")
		page.pick_buttons.starter.pressed.emit();page.confirm.pressed.emit()
		if not ck(disk().profile[Office.KEY].roles["113"].uid==uid and disk().profile.pets.starter.birth6.uid==uid and click("返回地图") and await reload_host(),"true appointed native UID cold load"):done();return
	var before=disk().profile
	if not ck(click("进入斗法") and not ui.sim.soul_receipt.is_empty(),"real original body start receipt"):done();return
	ck(ui.sim.soul_receipt.cap==300 and ui.sim.soul_receipt.bp==0 and ui.sim.soul_receipt.uid==uid,"actual zero-star source cap and raw bonus")
	if not ck(click("返回地图") and not disk().profile.has(Soul.KEY) and disk().profile.wins==2,"ordinary quit yields no soul"):done();return
	var won=await genuine_win()
	if not ck(not won.is_empty(),"actual third normal victory"):done();return
	var count=Soul.killed_count(won)
	var profile=disk().profile;var l=Soul.ledger(profile)
	if not ck(count>0 and Soul.voluntary_owner_present(won) and l.get("balance",0)==count*10 and l.earned==count*10 and l.redeemed==0 and profile.wins==3 and profile.gold==216 and profile.pets.starter.birth6.uid==uid,"actual defeated original enemies produce one real balance, ordinary payout once"):done();return
	if not ck(await reload_host() and Soul.ledger(disk().profile)==l and click("幻兽官职"),"true soul balance survives original game cold load"):done();return
	page=office_page();page.soul_requested.emit();await process_frame
	var dialog=ui.get_node_or_null("ShuraSoulExchange")
	if not ck(is_instance_valid(dialog) and not dialog.preview.disabled and dialog.info.text.contains(str(l.balance)),"actual exchange dialog with earned visible balance"):done();return
	stable=FileAccess.get_file_as_bytes(SLOT);dialog.preview.pressed.emit();var quote=dialog.planned
	if not ck(quote.ok and quote.amount==l.balance and quote.xp==l.balance*2,"preview exact all actual souls and owner XP"):done();return
	dialog.cancel.pressed.emit();ck(FileAccess.get_file_as_bytes(SLOT)==stable and dialog.planned.is_empty(),"real cancel no consumption")
	dialog.preview.pressed.emit();ui.block_save=true;dialog.yes.pressed.emit();ui.block_save=false
	ck(FileAccess.get_file_as_bytes(SLOT)==stable and Soul.ledger(disk().profile)==l,"actual rejected store keeps complete soul ledger and XP")
	dialog.preview.pressed.emit();dialog.yes.pressed.emit()
	var after=disk().profile;var end=Soul.ledger(after)
	if not ck(end.balance==0 and end.redeemed==l.balance and end.earned==l.earned and after.level==quote.after.level and after.xp==quote.after.xp and after.gold==profile.gold and after.wins==profile.wins and after.pets.starter.birth6.uid==uid and dialog.preview.disabled,"actual all conversion no extra currency or victory, no repeat"):done();return
	dialog.queue_free();await process_frame;click("返回地图")
	ck(await reload_host() and Soul.ledger(disk().profile)==end and disk().profile.level==after.level,"real final cold load")
	evidence={"earned_before":l.balance,"converted":end.redeemed,"xp":quote.xp,"killed_source_enemies":count,"wins":after.wins,"silver":after.gold,"hero_level_before":profile.level,"hero_level_after":after.level,"original_starter_same":after.pets.starter.birth6.uid==uid}
	done()
