extends "res://tests/breeder_host.gd"
## Real ordinary victories and actual unlocked/activated states, independent body limits.
const Body=preload("res://game/body_expball.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Feed=preload("res://game/pet_feed.gd")
var outcomes={}
func done():
	if failures.is_empty() and outcomes.is_empty():failures.append("未完成实际冷载/出战终点")
	if is_instance_valid(ui):ui.free();ui=null
	print("BODY_EXPBALL_HOST ",JSON.stringify({"passed":passed,"failures":failures,"observed":outcomes,"scope":"Godot4.6 Linux headless actual host; isolated hero level_xp40, Yuan unlock13 and basis40; not Win11 GUI"}));quit(0 if failures.is_empty() else 1)
func equip_widget():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "body_ball_popup" in n:return n
	return null
func open_ball(right_click:bool=false):
	var page=equip_widget()
	if not ck(page!=null,"ordinary actual backpack page"):return null
	if right_click:
		var found=false
		for cell in page.cells:
			if cell.get_meta("item_id","")==Body.ITEM:
				var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true
				cell.gui_input.emit(e);found=true;break
		if not ck(found,"actual equipped-bag cell right-click signal"):return null
	else:
		if not ck(click("经验值球 · 本机补给"),"visible ordinary backpack ball supply entry"):return null
	var w=page.body_ball_popup
	if not ck(is_instance_valid(w),"actual body popup instantiated"):return null
	if not ck(w.model.source_model.ball_row.get("id")==Body.ITEM and w.model.source_model.ball_row.source_emoney==29 and w.model.price()==18,"same verified original 8003030, separate original29 and local18"):return null
	return w
func tab(w,key:String)->bool:return press(w.hero_tab if key=="person" else w.yuan_tab) and w.tab==key
func buy(w,lock_test:bool=false)->bool:
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var qty=int(before.inventory.get(Body.ITEM,0))
	if lock_test:
		if not ck(tab(w,"yuan") and not w.approve.visible and tab(w,"person") and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"actual alternate target selection is read-only, without debiting"):return false
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated actual purchase lock"):return false
		var denied=press(w.buy);DirAccess.remove_absolute(lock)
		if not ck(denied and ui.profile==before and raw==FileAccess.get_file_as_bytes(SLOT) and w.warning.text.contains("保存失败"),"purchase lock no mutation"):return false
	if not ck(press(w.buy) and not w.approve.visible and w.pending.is_empty(),"actual one-time ordinary ball purchase"):return false
	var expected=before.duplicate(true);expected.gold=int(before.gold)-18;expected.inventory[Body.ITEM]=qty+1
	return ck(Compare.same_data(ui.profile,expected) and Compare.same_data(disk().profile,expected),"same physical inventory 8003030, -18 earned silver only")
func use_ball(w,body:String,human:int,br:int,y:int,lock_test:bool=false)->bool:
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var q=w.model.check(before,w.tab,"use")
	if not ck(q.ok and q.target.body==body and q.added==80,"exact chosen body "+body+" / local80"):return false
	if lock_test:
		if not ck(w.shown_plans.use.q.ok and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw and not w.approve.visible,"actual displayed use quote is read-only before the explicit one-step use"):return false
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated body use write lock"):return false
		var denied=press(w.use);DirAccess.remove_absolute(lock)
		if not ck(denied and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw and w.warning.text.contains("保存失败"),"use failure does not alter any target or count"):return false
	if not ck(press(w.use) and not w.approve.visible and w.pending.is_empty(),"one confirmed body use"):return false
	var expected=before.duplicate(true);var step=40
	if body=="hero":expected.level=int(before.level)+floori((int(before.xp)+80)/40.0);expected.xp=(int(before.xp)+80)%step
	elif body=="breeder":
		var s=B.state(before);s.level+=floori((s.xp+80)/40.0);s.xp=(s.xp+80)%step;expected[B.KEY]=s
	else:
		var rec:Dictionary=expected[Yuan.KEY];rec.level=int(rec.level)+floori((int(rec.xp)+80)/40.0);rec.xp=(int(rec.xp)+80)%step
	var day=q.daily.duplicate(true);day.human=human;day.breeder=br;day.yuan=y;expected[Body.KEY]=day
	var count=int(expected.inventory[Body.ITEM])-1
	if count==0:expected.inventory.erase(Body.ITEM)
	else:expected.inventory[Body.ITEM]=count
	var view=equip_widget()
	var clean=not (count==0 and view.selected==Body.ITEM)
	return ck(Compare.same_data(ui.profile,expected) and Compare.same_data(disk().profile,expected) and clean and view.receipt_item=="","exact only "+body+" XP/level and real pack selection; other body, pets, wins/claimed, counts, no false purchase badge")
func hero_turn()->bool:
	var deadline=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud_=ui.stage.get_node("BattleHUD")
		if ui.sim.actor=="hero1" and not hud_.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud_.cast_lock and not click("防御"):return false
	return false
func run():
	root.size=Vector2i(900,570)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-body-ball-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not preload("res://app/persistence.gd").slot_artifacts(SLOT),"isolated actual new role"):done();return
	var file=FileAccess.open("user://rules.local.json",FileAccess.WRITE);file.store_string('{"level_xp":40}');file.close()
	file=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);file.store_string('{"unlock_level":13,"level_xp":40}');file.close()
	if not ck(await boot() and ui.screen=="creation" and ui.book.values.level_xp==40,"actual creation with explicit local XP pacing"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"native chosen school"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="双修食球";frm.name_input.text_changed.emit("双修食球")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and ui.profile.gold==0 and R.opening_mode(ui.profile)=="adventure" and not ui.profile.has(Yuan.KEY),"real default new body with no cash or Yuan"):done();return
	if not ck(equipment(),"new person's backpack"):done();return
	var w=open_ball();if w==null:done();return
	ck(w.original_hero and w.buy.disabled and w.use.disabled and tab(w,"yuan") and w.buy.disabled and w.use.disabled,"original player body, zero money, unformed Yuan cannot use")
	w.close();await process_frame
	if not ck(click("返回探索"),"leave source window"):done();return
	for i in range(6):
		if not ck(await timed_win(),"actual regular victory "+str(i+1)):done();return
	if not ck(ui.profile.wins==6 and ui.profile.gold==432 and ui.profile.level==19 and ui.profile.xp==30,"six ordinary wins fund all twenty body balls plus two spare; natural hero growth under test policy"):done();return
	if not ck(equipment() and click("元婴") and ui.screen=="yuanying" and click("凝结元婴"),"actual original Yuan formation page"):done();return
	var yp=null
	for n in ui.body.get_children():
		if "confirm" in n and "awaken" in n:yp=n;break
	if not ck(yp!=null and yp.confirm.visible,"formation preview actual UI"):done();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Yuan.status(ui.profile).get("exists",false) and ui.profile[Yuan.KEY].level==1 and click("返回人物"),"Yuan genuinely formed with initial own level and source"):done();return
	w=open_ball();if w==null:done();return
	if not ck(tab(w,"person") and w.model.target(ui.profile,"person").body=="hero","default person tab chooses real principal body"):done();return
	for i in range(1,4):
		if not ck(buy(w,i==1) and use_ball(w,"hero",i,0,0,i==1),"principal ordinary ball "+str(i)):done();return
	if not ck(ui.profile.level==25 and ui.profile.xp==30 and ui.profile[Yuan.KEY].level==1,"three actual hero balls, no Yuan XP"):done();return
	w.close();await process_frame
	if not ck(press(ui.body.find_child("BreederOpen",true,false)),"actual cultivation panel"):done();return
	var bp=breeder()
	if not ck(bp!=null and press(bp.request) and press(bp.approve) and B.active(ui.profile) and click("返回人物装备"),"actual activated breeder status, not injected"):done();return
	w=open_ball();if w==null:done();return
	if not ck(w.hero_tab.text.contains("保育") and w.model.target(ui.profile,"person").body=="breeder","person tab visibly routes to current supported cultivation"):done();return
	for i in range(1,8):
		if not ck(buy(w) and use_ball(w,"breeder",3+i,i,0),"breeder ball "+str(i)):done();return
	if not ck(B.state(ui.profile).level==14 and B.state(ui.profile).xp==0 and ui.profile.level==25 and ui.profile.xp==30 and ui.profile[Body.KEY].human==10 and ui.profile[Body.KEY].breeder==7,"7 breeder balls yield level14 and share existing 3 human uses"):done();return
	w.close();await process_frame
	if not ck(click("返回探索") and click("捕兽与出征") and click("孵化所"),"actual original incubator while breeder active"):done();return
	var pp=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "hatch_panel" in n:pp=n;break
	var hp=pp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok,45000) and hp.service.quote().seconds==54 and hp.caption.text.contains("54"),"actual next real egg quote 180-14*9=54 seconds; no fake purchase"):done();return
	if not ck(click("返回探索") and equipment(),"return to real body supply"):done();return
	w=open_ball();if w==null:done();return
	if not ck(tab(w,"yuan") and w.yuan_face.texture!=null and w.model.target(ui.profile,"yuan").body=="yuan","explicit real original Yuan face/identity independent of active breeder"):done();return
	for i in range(1,11):
		if not ck(buy(w) and use_ball(w,"yuan",10,7,i),"independent Yuan ball "+str(i)):done();return
	if not ck(ui.profile[Yuan.KEY].level==21 and ui.profile[Yuan.KEY].xp==0 and B.active(ui.profile) and B.state(ui.profile).level==14 and ui.profile.level==25 and ui.profile[Body.KEY].yuan==10,"actual Yuan20 level increase, other principal/cultivation unchanged"):done();return
	if not ck(buy(w) and buy(w) and ui.profile.gold==36 and int(ui.profile.inventory[Body.ITEM])==2,"two extra actual paid spare balls"):done();return
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(w.use.disabled and w.use.tooltip_text.contains("上限") and not press(w.use) and tab(w,"person") and w.use.disabled and w.use.tooltip_text.contains("上限") and not press(w.use) and ui.profile==before and raw==FileAccess.get_file_as_bytes(SLOT),"both real ten-use caps with stocked balls refused"):done();return
	w.close();await process_frame
	if not ck(click("返回探索"),"return real map before cold"):done();return
	var durable=ui.profile.duplicate(true);var disk_bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and Compare.same_data(ui.profile,durable) and disk_bytes==FileAccess.get_file_as_bytes(SLOT),"cold all body totals and stock persist byte-for-byte"):done();return
	if not ck(equipment(),"actual ordinary bag after cold"):done();return
	w=open_ball(true);if w==null:done();return
	ck(w.use.disabled and tab(w,"yuan") and w.use.disabled and w.count_label.text.contains("10/10"),"right-click existing ordinary ball reopens both actual target caps")
	w.close();await process_frame
	if not ck(press(ui.body.find_child("BreederOpen",true,false)),"return cultivation to exit"):done();return
	bp=breeder()
	if not ck(press(bp.exit_request) and press(bp.approve) and not B.active(ui.profile) and click("返回人物装备"),"actual exit, keep14 levels"):done();return
	w=open_ball();if w==null:done();return
	ck(w.model.target(ui.profile,"person").body=="hero" and w.use.disabled,"exiting cultivation does not reset shared principal10")
	w.close();await process_frame
	if not ck(click("返回探索") and click("进入斗法") and await hero_turn(),"ordinary real battle after feeding"):done();return
	var sim=ui.sim;var yr=Yuan.status(ui.profile).data;var stat=Yuan.stats(yr,Yuan.policy())
	if not ck(sim.yuan_active=="hero" and click("辅助") and click("元婴参战") and sim.yuan_active=="yuan" and sim.units.hero1.source_appearance==Yuan.FACE and sim.units.hero1.max_hp==stat.hp and sim.units.hero1.atk==stat.atk,"real body switch only in combat; new Yuan actual HP/attack and native portrait"):done();return
	outcomes={"human":{"lv":ui.profile.level,"xp":ui.profile.xp},"breeder":B.state(ui.profile),"yuan":{"lv":yr.level,"xp":yr.xp,"hp":stat.hp,"atk":stat.atk},"daily":ui.profile[Body.KEY],"gold":ui.profile.gold,"remaining":ui.profile.inventory[Body.ITEM],"wins":ui.profile.wins,"actual_yuan_body":sim.units.hero1.source_appearance}
	done()
