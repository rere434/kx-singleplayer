extends "res://tests/task_overview_host.gd"
## Actual fresh adventure, native UI, real travel/ordinary timer battle.
## No injected reward/currency/experience/action or native appearance.
const QKEY="native_hunt_3560"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("COMB_HUNT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func total(p:Dictionary)->int:return int(p.level)*int(ui.book.values.level_xp)+int(p.xp)
func go_granny()->bool:
	if not ck(show_row("3560") and press(overview().route_btn) and not overview().visible,"master log tracks actual source NPC"):return false
	var w=ui.world_view
	if not ck(await wait_until(func():return w.state().steps_left==0 and w.can_talk_source_quest(),60000) and w.state().poi_npc_id=="4180" and w.state().poi_cell==[54,73],"real walk to Granny 4180 at original(54,73)"):return false
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_F;w._unhandled_key_input(e)
	var j=journal()
	return ck(j.page.visible and j.page.tab=="hunt" and j.hunt_id=="3560" and not j.page.hunt_action.disabled,"actual nearby F opens selected comb contract")
func enter_combat()->bool:
	if not ck(show_row("3560","active") and press(overview().route_btn),"existing master target path"):return false
	var w=ui.world_view
	if not ck(await wait_until(func():return w.state().steps_left==0,60000) and w.state().cell==[51,61] and w.state().poi_cell==[51,61] and w.state().poi_domain=="10089" and w.state().poi_npc_id=="","real walk reaches original comb target"):return false
	if not ck(show_row("3560","active") and press(overview().open_btn),"actual source journal action, not a fabricated reward"):return false
	var j=journal()
	if not ck(j.page.visible and j.hunt_id=="3560" and j.page.hunt_action.text=="挑战小丫头" and not j.page.hunt_action.disabled,"exact source challenge visible and enabled"):return false
	var exact=j.hunt.src.face.get_image().get_data()
	if not ck(press(j.page.hunt_action) and ui.screen=="battle" and ui.hunt_session.quest.contract_id=="3560" and ui.sim.battle_id=="","native challenge starts bound dedicated battle, no ordinary receipt"):return false
	await process_frame
	return ck(ui.sim.units.enemy1.source_type=="221600" and ui.sim.units.enemy2.source_type=="221600" and ui.sim.units.enemy1.source_appearance=="face_481" and ui.stage.hunt_face_count==2 and ui.stage.hunt_faces.enemy1.get_image().get_data()==exact and ui.stage.hunt_faces.enemy2.get_image().get_data()==exact and not ui.stage.loaded.enemy1 and not ui.stage.loaded.enemy2,"two actual source portraits exact pixels, not fake 3D material")
func leave_hunt()->bool:
	var b=ui.stage.get_node("BattleHUD").leave_btn
	if not press(b):return false
	await process_frame
	return ui.screen=="world" and ui.hunt_session.is_empty() and ui.world_view.state().cell==[51,61]
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-comb-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated formal fresh slot"):done();return
	if not ck(await boot() and ui.screen=="creation","normal --play creation"):done();return
	var f=form(ui.body)
	if not ck(f!=null and f.service.schools.has(4),"actual original Zen school"):done();return
	if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="桃梳行者";f.name_input.text_changed.emit("桃梳行者")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"natural one-pet fresh role, no injections"):done();return
	var start=ui.profile.duplicate(true);var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(open_overview() and await wait_until(func():return not overview().loading and journal()._hunts.has("3560"),120000),"master journal checks original source"):done();return
	var h=overview()
	if not ck(row(h,"3560").cat=="available" and select_row("3560") and h.prize.text.contains("181") and h.prize.text.contains("18133") and h.prize.text.contains("21760") and FileAccess.get_file_as_bytes(SLOT)==before,"correct actual local vs original reward, no automatic admission"):done();return
	if not await map_route("5topure05-01","3560",true):done();return
	if not await go_granny():done();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	var act=journal().page.hunt_action
	if not ck(act.text=="受领委托" and DirAccess.make_dir_absolute(lock)==OK and press(act) and not ui.profile.has(QKEY) and FileAccess.get_file_as_bytes(SLOT)==before,"failed onsite accept makes no progress or write"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(act) and ui.profile[QKEY].accepted and disk().profile[QKEY].accepted and disk().profile[QKEY].combs==0 and str(disk().profile[QKEY].source_stamp).length()==64,"actual acceptance writes isolated contract, zero material"):done();return
	journal().page.hide()
	for i in range(6):
		var raw=FileAccess.get_file_as_bytes(SLOT)
		if not await enter_combat():done();return
		if i==0:
			if not ck(await leave_hunt() and ui.profile[QKEY].combs==0 and FileAccess.get_file_as_bytes(SLOT)==raw,"real escape gives no comb and no ordinary prize"):done();return
			continue
		if i==1 and not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated test locks real receipt"):done();return
		if not ck(click("自动 / 手动") and await wait_until(func():return ui.sim.result!="",120000),"natural timed battle reaches real conclusion"):DirAccess.remove_absolute(lock);done();return
		print("COMB_TIMED ",JSON.stringify({"number":i,"result":ui.sim.result,"round":ui.sim.round_no,"hero_hp":ui.sim.units.hero1.hp}))
		if not ck(ui.sim.result=="win","genuine timed victory "+str(i)):DirAccess.remove_absolute(lock);done();return
		if i==1:
			if not ck(ui.profile[QKEY].combs==0 and FileAccess.get_file_as_bytes(SLOT)==raw and ui.stage.find_child("RetryHuntReceipt",true,false)!=null,"whole victory receipt withheld while lock held"):DirAccess.remove_absolute(lock);done();return
			DirAccess.remove_absolute(lock)
			if not ck(click("重试保存委托进度"),"actual retry saves same real win after unlock"):done();return
		if not ck(ui.hunt_session.settlement.get("ok",false) and disk().profile[QKEY].combs==i and ui.profile[QKEY].combs==i and ui.profile.gold==start.gold and ui.profile.wins==start.wins and total(ui.profile)==total(start) and Compare.same_data(ui.profile.pets,start.pets),"one comb per real victory, no ordinary XP, pets or money"):done();return
		var saved=FileAccess.get_file_as_bytes(SLOT);ui.refresh_battle()
		if not ck(FileAccess.get_file_as_bytes(SLOT)==saved,"same actual battle cannot replay reward"):done();return
		stations.append({"win":i,"rounds":ui.sim.round_no,"combs":i})
		if not ck(await leave_hunt(),"leave to original target, no change of contract"):done();return
		if i==2:
			if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and ui.world_view.state().cell==[51,61] and ui.profile[QKEY].combs==2 and FileAccess.get_file_as_bytes(SLOT)==saved,"cold boot resumes real source map and two materials without duplicate"):done();return
	if not ck(show_row("3560","ready") and press(overview().open_btn) and journal().page.hunt_action.disabled and journal().page.hunt_action.text=="交付5份桃木梳","no sixth challenge or remote hand-in after five actual wins"):done();return
	journal().page.hide()
	if not await go_granny():done();return
	act=journal().page.hunt_action
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(DirAccess.make_dir_absolute(lock)==OK and press(act) and ui.profile[QKEY].combs==5 and total(ui.profile)==total(start) and FileAccess.get_file_as_bytes(SLOT)==raw,"failed actual turn-in keeps all five materials and XP unchanged"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(act) and disk().profile[QKEY].combs==0 and disk().profile[QKEY].completed==1 and not disk().profile[QKEY].accepted and disk().profile[QKEY].last_xp==181 and total(ui.profile)-total(start)==181,"same real onsite turn-in gives exactly181 local player XP once"):done();return
	var p=disk().profile
	if not ck(p.gold==start.gold and p.wins==start.wins and Compare.same_data(p.pets,start.pets) and Compare.same_data(p.get("inventory",{}),start.get("inventory",{})) and not p.has("native_hunt_3556") and not p.has("native_hunt_3557") and not p.has("native_patrol_3606") and not p.has("native_patrol_3607"),"other contracts and ordinary currency/loot/pets untouched"):done();return
	var paid=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and ui.profile[QKEY].completed==1 and total(ui.profile)-total(start)==181 and FileAccess.get_file_as_bytes(SLOT)==paid,"cold boot retains sole onsite receipt"):done();return
	if not ck(show_row("3560") and await wait_until(func():return not overview().loading,120000) and row(overview(),"3560").cat=="available" and FileAccess.get_file_as_bytes(SLOT)==paid,"loop opens for explicit next acceptance, never silently pays again"):done();return
	stations.append({"completed":1,"local_xp":181,"original_hero":18133,"original_yuan":21760,"paid_silver":0,"ordinary_wins":0,"presentation":"exact source Face481 / 10481.dds, no monster481 model"})
	done()
