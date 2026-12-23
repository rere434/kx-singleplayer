extends "res://tests/school_created_host.gd"
## Fresh actual adventure role, real ordinary battle timers, standard UI. All disk locks
## are deliberately isolated test errors; no source, equipment, gold, XP or result injection.
const B=preload("res://game/breeder_policy.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const R=preload("res://game/role_creation.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var route=[]
func wait_until(cb:Callable,ms:int=60000)->bool:
	var deadline=Time.get_ticks_msec()+ms
	while not cb.call() and Time.get_ticks_msec()<deadline:await process_frame
	return cb.call()
func press(b)->bool:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func boot()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	return await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false))
func equipment()->bool:return click("幻兽与装备") and click("装备与战利品")
func breeder():
	return ui.body.find_child("BreederPage",true,false)
func hud():
	return ui.world_view.get_node_or_null("ExplorationHUD") if ui.screen=="world" else null
func find_hatch():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "hatch_panel" in n:return n.hatch_panel
	return null
func step_route(name:String):
	var s=B.state(ui.profile)
	var fact={"stage":name,"gold":ui.profile.gold,"wins":ui.profile.wins,"hero_xp":ui.profile.xp,"hero_lv":ui.profile.level,"breeder":s,"pet":ui.profile.pets.get("starter",{}),"sha":FileAccess.get_sha256(SLOT)}
	route.append(fact)
	print("BREEDER_ROUTE ",JSON.stringify({"stage":name,"gold":fact.gold,"wins":fact.wins,"hero_xp":fact.hero_xp,"hero_lv":fact.hero_lv,"breeder":s,"pet_xp":fact.pet.get("xp"),"pet_lv":fact.pet.get("level")}))
func timed_win(block_write:bool=false)->bool:
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	for attempt in 4:
		if not click("进入斗法"):return false
		var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
		if block_write and not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated ordinary reward writer blocked"):return false
		if not click("自动 / 手动") or not await wait_until(func():return ui.sim.result!="",120000):
			if block_write:DirAccess.remove_absolute(lock)
			return false
		var won=ui.sim.result=="win";print("BREEDER_TIMED_BATTLE ",JSON.stringify({"result":ui.sim.result,"round":ui.sim.round_no,"hero":ui.sim.units.hero1.hp,"win_before":before.wins}))
		if block_write:
			if won:
				ck(ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw and ui.stage.find_child("RetryOrdinaryReward",true,false)!=null,"failed real victory save leaves all XP, gold, pets, receipt and bytes unchanged")
				ck(click("重试保存战利品") and ui.profile==before,"retry while still locked cannot pay")
			DirAccess.remove_absolute(lock)
			if won and not ck(click("重试保存战利品") and ui.profile.wins==before.wins+1,"unlock then same real victory saves exactly once"):return false
		if won:
			if not ck(ui.profile.wins==before.wins+1 and ui.profile.gold==before.gold+int(ui.book.values.reward_gold),"actual earned ordinary silver and win"):return false
			var after=ui.profile.duplicate(true);ui.refresh_battle()
			ck(ui.profile==after,"same receipt cannot pay twice")
			return click("返回地图")
		if not click("返回地图"):return false
		block_write=false
	return false
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-breeder-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"blank isolated formal slot"):done();return
	if not ck(await boot() and ui.screen=="creation","ordinary first-time --play reaches formal creation"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"real Zen creation source"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="竹境育师";frm.name_input.text_changed.emit("竹境育师")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and R.opening_mode(ui.profile)=="adventure" and ui.profile.pets.size()==1 and ui.profile.gold==0 and not ui.profile.has(B.KEY),"real new role default no breeder state, one original native pet, zero gold"):done();return
	var original_level=int(ui.profile.level);var original_xp=int(ui.profile.xp)
	step_route("start")
	if not ck(equipment(),"actual equipment entry"):done();return
	var entry=ui.body.find_child("BreederOpen",true,false)
	if not ck(entry is TextureButton and entry.get_meta("original_control","")=="Equip_CultivationBtn" and entry.texture_normal!=null and press(entry),"actual original four-state cultivation button opens page"):done();return
	var pg=breeder()
	if not ck(pg!=null and not B.active(ui.profile) and pg.level_label.text.contains("等级  0") and pg.effect.text.contains("180秒"),"original principle shown at Lv0; new egg base180"):done();return
	var blank=FileAccess.get_file_as_string(SLOT)
	if not ck(press(pg.request) and press(pg.cancel_btn) and not ui.profile.has(B.KEY) and FileAccess.get_file_as_string(SLOT)==blank,"cancel activation doesn't write optional state"):done();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(pg.request) and DirAccess.make_dir_absolute(lock)==OK and press(pg.approve) and not ui.profile.has(B.KEY) and FileAccess.get_file_as_string(SLOT)==blank,"failed activation save retains exact old file"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(pg.request) and press(pg.approve) and B.active(ui.profile) and ui.profile[B.KEY]==B.empty().merged({"active":true},true) and disk().profile[B.KEY].active,"intentional confirmed entry saves only actual mode"):done();return
	if not ck(click("返回人物装备") and click("返回探索"),"return to normal world from discipline page"):done();return
	if not ck(await wait_until(func():return hud()!=null and hud().breeder_marker.visible and hud().breeder_exit.visible,3000),"real world status and exit visible only when active"):done();return
	for i in range(1,4):
		if not ck(await timed_win(i==1),"real timed ordinary victory "+str(i)):done();return
		var s=B.state(ui.profile);var total=i*int(ui.book.values.reward_xp)
		if not ck(ui.profile.level==original_level and ui.profile.xp==original_xp and s.level==total/int(ui.book.values.level_xp) and s.xp==total%int(ui.book.values.level_xp) and s.active,"all ordinary player XP diverted exactly once; real hero level frozen"):done();return
		step_route("win%d"%i)
	if not ck(B.state(ui.profile).level==1 and B.state(ui.profile).xp==35 and ui.profile.gold==216 and ui.profile.pets.starter.level==2 and ui.profile.pets.starter.xp==40,"three real45 XP wins give Lv1/35XP while actual native pet gains usual 40XP each"):done();return
	# Controlled anti-leak checks on copies of the actual earned profile.
	var frozen=ui.profile.duplicate(true);var not_ordinary=frozen.duplicate(true)
	var test=ui.growth.claim_reward(not_ordinary,{"result":"win","battle_id":"qa-exp-only-nonordinary"},false)
	ck(test.ok and B.state(not_ordinary)==B.state(frozen) and not_ordinary.xp==frozen.xp+45,"guard-only nonordinary receipt cannot divert even when mode active (not a claimed quest play)")
	if not ck(click("捕兽与出征") and click("孵化所"),"reach actual compact incubator"):done();return
	var hp=find_hatch()
	if not ck(hp!=null and await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok,45000),"actual catalog asynchronously available"):done();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().ok and hp.service.quote().species=="100110" and hp.service.quote().seconds==171 and hp.caption.text.contains("171") and hp.service.cfg.seconds==180,"Lv1 actual sea lion quote171 seconds from real base180"):done();return
	var before_egg=FileAccess.get_file_as_string(SLOT)
	if not ck(press(hp.buy_btn) and DirAccess.make_dir_absolute(lock)==OK and press(hp.confirm_btn) and ui.profile.gold==216 and not ui.profile.has(Hatch.KEY) and FileAccess.get_file_as_string(SLOT)==before_egg,"real egg write failure preserves full mode, silver and inventory"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(hp.buy_btn) and press(hp.confirm_btn) and ui.profile.gold==176 and ui.profile.has(Hatch.KEY),"confirmed ordinary real earned silver buys one shortened egg"):done();return
	var job=hp.service.job()
	if not ck(job.pet.type_id=="100110" and int(job.due)-int(job.started)==171 and job.paid==40,"saved exact 171 second delay, real original pet record"):done();return
	if not ck(click("返回探索"),"return to real world without resetting paid egg"):done();return
	var after_egg=FileAccess.get_file_as_string(SLOT)
	var loaded=await boot();var continued=ui.screen=="world"
	var same_job=Compare.same_data(ui.profile.get(Hatch.KEY,{}).get("job",{}),job)
	var same_bytes=FileAccess.get_file_as_string(SLOT)==after_egg
	print("BREEDER_COLD ",JSON.stringify({"loaded":loaded,"screen":ui.screen,"mode":B.state(ui.profile),"same_job":same_job,"same_bytes":same_bytes}))
	if not ck(loaded and continued and B.active(ui.profile) and B.state(ui.profile).level==1 and same_job and same_bytes,"cold continuation of mode and already-paid exact duration, no reward replay"):done();return
	if not ck(await wait_until(func():return hud()!=null and hud().breeder_exit.visible,3000) and press(hud().breeder_exit),"actual HUD exit button opens confirmation"):done();return
	var dialog=ui.world_view.get_node("BreederExitConfirm")
	dialog.get_cancel_button().pressed.emit();await process_frame
	ck(B.active(ui.profile) and FileAccess.get_file_as_string(SLOT)==after_egg,"cancel HUD exit keeps active")
	if not ck(press(hud().breeder_exit),"reopen exit request"):done();return
	dialog=ui.world_view.get_node("BreederExitConfirm");dialog.get_ok_button().pressed.emit();await process_frame
	if not ck(not B.active(ui.profile) and B.state(ui.profile).level==1 and B.state(ui.profile).xp==35 and Compare.same_data(ui.profile[Hatch.KEY].job,job) and ui.profile.gold==176 and not disk().profile[B.KEY].active,"actual exit preserves trained rank, paid egg and silver"):done();return
	var before_normal=B.state(ui.profile)
	if not ck(await timed_win(),"real first normal timed win after exit"):done();return
	ck(ui.profile.xp==original_xp+45 and ui.profile.level==original_level and B.state(ui.profile)==before_normal and Compare.same_data(ui.profile[Hatch.KEY].job,job) and ui.profile.gold==248,"normal player experience resumes; trained rank and original egg due retained")
	step_route("normal_after_exit")
	stations.append({"route":route.map(func(r):return {"stage":r.stage,"gold":r.gold,"wins":r.wins,"hero_xp":r.hero_xp,"hero_lv":r.hero_lv,"breeder":r.breeder}),"real_egg_seconds":int(job.due)-int(job.started)})
	done()
