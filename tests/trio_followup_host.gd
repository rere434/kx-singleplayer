extends "res://tests/trio_branch_host.gd"
const Follow=preload("res://game/trio_followup_lessons.gd")
const Yuan=preload("res://game/yuan_ying.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("TRIO_FOLLOWUP_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func page():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("tree_point"):return n
	return null
func learn_ui(pg,id:String)->bool:
	return click(str(pg.model.rows[id].name)) and preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.martial_lessons.known.has(id)
func hero_turn()->bool:
	var t=Time.get_ticks_msec()+70000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:
		if not await active():continue
		if ui.sim.actor=="hero1":return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not click("防御"):return false
	return false
func action(label:String,id:String,target:String)->bool:
	var hud=ui.stage.get_node("BattleHUD")
	if not click("法术") or not click(label) or hud.chosen!=id:return false
	ui.stage.target_picked.emit(target);return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [3,4] and h.get_file().begins_with("kx-trio-followup-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh character"):done();return
	if sid==4:
		# Isolated progression threshold only; original level gate still 33.
		var file=FileAccess.open("user://rules.local.json",FileAccess.WRITE);file.store_string('{"level_xp":10}');file.close()
		file=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);file.store_string('{"unlock_level":13,"initial_level":13,"level_xp":100}');file.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var end=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<end:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
	var frm=form(ui.body)
	if frm.chosen!=sid:frm.school_buttons[sid].pressed.emit()
	frm.body_buttons[0].pressed.emit();frm.name_input.text="后续研习";frm.name_input.text_changed.emit("后续研习")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and Role.opening_mode(ui.profile)=="adventure" and ui.profile.level==13,"actual formal character"):done();return
	var id=Follow.FollowIDs[sid];var fact=Follow.FollowData[id]
	var wins=1 if sid==3 else 5
	for i in wins:
		if not ck(await earn(),"real earned victory "+str(i+1)):done();return
	if not ck(int(disk().profile.gold)==72*wins and disk().profile.level>=fact.level and click("本门修习"),"real earned source skill level; no direct level modification"):done();return
	var pg=page()
	if not ck(pg!=null and pg.model.rows.has(id) and pg.tabs[id].icon!=null and pg.board.texture!=null and pg.board_nodes.has(id)==(sid==4),"original source icon/real slot vs intentional unsupported coordinate"):done();return
	if not ck(click(fact.name) and pg.pick==id and pg.btn.disabled and not preload("res://tests/school_ui_actions.gd").can_buy(ui),"prerequisite visibly locked"):done();return
	if sid==4:
		if not ck(learn_ui(pg,"400028"),"first actual basic forelesson"):done();return
	if not ck(learn_ui(pg,fact.pre),"actual preceding acquired skill"):done();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click(fact.name) and preload("res://tests/school_ui_actions.gd").inspect(ui) and FileAccess.get_file_as_bytes(SLOT)==raw,"inspect quote without saving"):done();return
	if not ck(learn_ui(pg,id) and ui.profile.martial_lessons.known.has(id),"single legal real follow-up lesson saved"):done();return
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host(),"cold restart actual earned follow-up"):done();return
	if sid==4:
		# Genuine creation through Yuan panel; isolated lower unlock explicitly
		# recorded above, no simulated inventory transfer.
		if not ck(click("幻兽与装备") and click("装备与战利品") and click("元婴") and click("凝结元婴"),"actual Yuan for same character"):done();return
		var yp=null
		for c in ui.body.get_children():
			if c.has_signal("back_requested"):yp=c;break
		if not ck(yp!=null and yp.confirm.visible,"real yuan confirmation"):done();return
		yp.confirm.get_ok_button().pressed.emit();await process_frame
		if not ck(click("返回人物") and click("返回探索") and Yuan.status(ui.profile).exists,"same body reserve ready"):done();return
	if not ck(click("进入斗法") and await hero_turn() and id in ui.sim.units.hero1.skills and not id in ui.sim.units.hero2.skills,"true ordinary battle new own skill"):done();return
	var s=ui.sim;var u=s.units.hero1;var mp=u.mp;var a=s.units.enemy1.hp;var b=s.units.enemy2.hp
	if sid==3:
		if not ck(action("烈风蚀骨　·　1 法力",id,"enemy2") and u.mp==mp-1 and s.units.enemy1.hp<a and s.units.enemy2.hp<b,"actual two enemy HP loss and MP1"):done();return
		evidence={"id":id,"wins":wins,"level":saved.level,"silver":saved.gold,"enemy_hp_loss":[a-s.units.enemy1.hp,b-s.units.enemy2.hp],"cost":1}
	else:
		var first=s.round_no
		if not ck(action("天雷返　·　23 法力",id,"hero1") and u.mp==mp-23 and s.units.enemy1.hp==a and s.units.enemy2.hp==b and Follow.pending(u),"actual original self-cast spends a full turn, no HP loss"):done();return
		if not ck(await hero_turn() and s.round_no==first+1 and Follow.ready_release(u,s.round_no) and Follow.initiative(u,s.round_no)==roundi(float(u.spd)*1.3),"actual next own round and temporary initiative priority"):done();return
		var before_release=s.units.enemy2.hp;var other=s.units.enemy1.hp;var release_mp=u.mp
		if not ck(action("天雷返·释放　·　0 法力",id,"enemy2") and s.units.enemy2.hp<before_release and s.units.enemy1.hp==other and u.mp==release_mp and not Follow.pending(u),"real selected single discharge, zero second MP; charge consumed"):done();return
		evidence={"id":id,"wins":wins,"level":saved.level,"silver":saved.gold,"charge_round":first,"release_round":first+1,"release_hp_loss":before_release-s.units.enemy2.hp,"cost":23,"isolated_level_xp":10}
		await create_timer(2.2).timeout
		if not ck(click("返回地图") and click("进入斗法") and await hero_turn(),"another genuine battle for switch interaction"):done();return
		s=ui.sim;u=s.units.hero1;mp=u.mp
		if not ck(action("天雷返　·　23 法力",id,"hero1") and await hero_turn() and Follow.pending(u),"same actual charge second battle"):done();return
		var blocked=s.yuan_switch_obstacle()!=""
		if not ck(click("辅助") and click("元婴参战"),"actual free switch attempt on stored charge"):done();return
		if blocked:
			ck(s.yuan_active=="hero" and Follow.pending(u),"accelerated turn cannot be handed to reserve")
			# Return from assist to a legal own turn, voluntarily defend to
			# relinquish the pending charge; later normal switch remains usable.
			click("打开指令列表")
			if not ck(click("防御") and not Follow.pending(u) and await hero_turn(),"actual defense cancels stored charge"):done();return
			if not ck(click("辅助") and click("元婴参战") and s.yuan_active=="yuan","next turn legitimate Yuan switch"):done();return
		else:
			ck(s.yuan_active=="yuan" and not Follow.pending(s.units.hero1) and not Follow.pending(s.yuan_reserve),"same initiative body switch cancels original charge, no inheritance")
		ck(not Follow.pending(s.units.hero1) and not Follow.pending(s.yuan_reserve) and s._skill("400020").phase=="charge" and s._skill("400020").cost==23,"new body cannot use original stored release")
		evidence["switch_acceleration_blocked"]=blocked;evidence["yuan_body"]=s.yuan_active
	await create_timer(2.2).timeout;click("返回地图");await process_frame
	done()
