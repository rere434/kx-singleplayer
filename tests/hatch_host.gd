extends "res://tests/penglai_ranks_host.gd"
const H=preload("res://game/egg_hatch.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("HATCH_HOST ",JSON.stringify({"passed":passed,"failed":failures,"observed":proof}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var sid="100110"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--species="):sid=a.trim_prefix("--species=")
	var expected={"100110":["海狮","10100110","monster_400"],"401800":["酋长","10401800","monster_480"]}
	if not ck(expected.has(sid),"chosen exact test species"):done();return
	var spec=expected[sid];var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-hatch-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not D.slot_artifacts(SLOT),"isolated new player"):done();return
	var f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"seconds":20}));f.close()
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽") and click("禅宗") and click("男修 · 0003"),"actual creation"):done();return
	var form=scan_view(ui.body,"creation_page");form.name_input.text="海风";form.name_input.text_changed.emit("海风")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.profile.gold==0,"new real profile"):done();return
	if not await fight_win():done();return
	var gold=int(ui.profile.gold)
	if not ck(click("捕兽与出征") and click("孵化所"),"existing actual pet screen embedded hatch tab"):done();return
	var page=scan_view(ui.body,"capture_page")
	var panel=page.hatch_panel
	var setup_deadline=Time.get_ticks_msec()+30000
	while (panel.service.panel_loading or panel.service.index.pool.phase=="verify") and Time.get_ticks_msec()<setup_deadline:await process_frame
	if sid!="100110":
		for i in panel.species_picker.item_count:
			if panel.species_picker.get_item_metadata(i).type_id==sid:panel.species_picker.select(i);panel.species_picker.item_selected.emit(i);break
	if not ck(panel.service.evidence.item==spec[1] and panel.face.texture!=null and page.tabs[4].icon!=null and click("核对购蛋"),"source-mapped sea lion, original portrait and original entrance DDS: "+panel.service.error):done();return
	if not ck(click("取消购蛋") and ui.profile.gold==gold and click("核对购蛋") and click("确认购蛋") and int(disk().profile.gold)==gold-40,"cancellation no debit, explicit buy debits only once"):done();return
	var job=ui.profile.egg_hatch.job.duplicate(true)
	if not ck(not click("领取"+spec[0]) and not click("核对购蛋") and ui.profile.egg_hatch.job.id=="hatched_1","no premature claim or duplicate purchase"):done();return
	if not ck(click("返回探索") and await fresh_home() and await world_from_home() and ui.profile.egg_hatch.job==JSON.parse_string(JSON.stringify(job)) and click("捕兽与出征") and click("孵化所"),"cold reopen preserves actual persisted job"):done();return
	page=scan_view(ui.body,"capture_page");panel=page.hatch_panel
	setup_deadline=Time.get_ticks_msec()+30000
	while (panel.service.panel_loading or panel.service.index.pool.phase=="verify") and Time.get_ticks_msec()<setup_deadline:await process_frame
	var deadline=Time.get_ticks_msec()+22000
	while panel.service.remaining()>0 and Time.get_ticks_msec()<deadline:await process_frame
	panel.refresh()
	if not ck(click("领取"+spec[0]) and page.tab_idx==2 and page.picked_pet=="hatched_1" and ui.profile.egg_hatch.job.is_empty() and ui.profile.pets.hatched_1.birth6==JSON.parse_string(JSON.stringify(job.pet.birth6)),"ready egg enters actual reserve, exactly the earlier stored individual"):done();return
	var before=ui.profile.pets.hatched_1.birth6.duplicate(true)
	if not ck(click("行历") and page.tab_idx==3 and page.journal_view.individuals.any(func(r):return r.key=="hatched_1" and r.acq.get("route")=="local_egg_hatch" and preload("res://game/pet_journal.gd").route_text(r).contains("非野捕")) and click("出征"),"existing journal retains own tab and distinct egg source"):done();return
	var party=page.system.field_party(ui.profile)
	if party.size()>=2:
		page.picked_pet=str(party[-1].id);page.refresh()
		if not ck(not page.btn_recall.disabled and click("召回到储备"),"request current deployed recall"):done();return
		if page.btn_recall.text=="仍要召回":
			if not ck(click("仍要召回"),"explicit existing high level recall warning"):done();return
		if not ck(page.system.field_party(ui.profile).size()==1,"actual empty seat after recall"):done();return
	page.picked_pet="hatched_1";page.refresh()
	if not ck(not page.btn_deploy.disabled and click("让它出征") and ui.profile.pets.hatched_1.deployed and click("返回探索"),"actual deploy and persist"):done();return
	if not ck(await fresh_home() and await world_from_home() and ui.profile.pets.hatched_1.birth6==before and ui.profile.pets.hatched_1.deployed and click("进入斗法"),"second cold reload keeps same pet and deployed seat into ordinary fight"):done();return
	var found=""
	for id in ["pet1","pet2"]:
		if ui.sim.units.get(id,{}).get("source_pet_id")=="hatched_1":found=id
	if not ck(found!="" and ui.sim.units[found].source_appearance==spec[2] and ui.sim.units[found].source_type==sid and "6101360" in ui.sim.units[found].skills and ui.stage.loaded.get(found,false) and ui.stage.actors[found].unit_id==spec[2],"real model, actual source species and certified spell in ordinary battle"):done();return
	if not ck(click("自动 / 手动"),"normal auto battle controls"):done();return
	var acted=false;var n=0
	while ui.sim.result=="" and n<700:
		var turn=str(ui.sim.actor);var old=int(ui.sim.units[found].mp);var hp=[int(ui.sim.units.enemy1.hp),int(ui.sim.units.enemy2.hp)]
		ui.auto_t.timeout.emit();await process_frame;n+=1
		if turn==found and int(ui.sim.units[found].mp)<old and (ui.sim.units.enemy1.hp<hp[0] or ui.sim.units.enemy2.hp<hp[1]):acted=true
	if not ck(acted,"hatched pet actually casts and damages an enemy"):done();return
	var result=ui.sim.result
	var sound=ui.stage.sk_fx.audio;sound.watch_retirement();var refs=sound.retirement_probes();refs.append_array(sound._streams.values().map(func(s):return weakref(s)))
	if not ck(click("返回地图") and ui.screen=="world" and sound.closed,"leave actual battle before teardown"):done();return
	var started=Time.get_ticks_msec()
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-started<3000:await process_frame
	ck(not refs.any(func(w):return w.get_ref()!=null),"arena-native playback and streams retired")
	proof={"battle_result":result,"gold_paid":40,"egg_item":spec[1],"species":sid,"actual_battle_slot":found,"uid":before.uid,"source":spec[2],"seconds":"isolated test override 20s; production 180s"}
	done()
