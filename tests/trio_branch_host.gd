extends "res://tests/three_schools_host.gd"
const Branch=preload("res://game/trio_branch_lessons.gd")
const Role=preload("res://game/role_creation.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("TRIO_BRANCH_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func earn()->bool:
	if not click("进入斗法") or not click("自动 / 手动"):return false
	var t=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.timeout.emit();await process_frame
	return ui.sim.result=="win" and click("返回地图")
func source_seed()->int:
	var r=RandomNumberGenerator.new()
	for i in range(1,200):
		r.seed=i
		if r.randf()<.70 and r.randf()<.70 and r.randf()>=.15 and r.randf()>=.15:return i
	return -1
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [3,4,5] and home.get_file().begins_with("kx-trio-branch-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"new isolated formal slot"):done();return
	var ids={3:"300005",4:"400028",5:"501001"}
	var id=Branch.IDS[sid];var old=ids[sid];var fact=Branch.DATA[id];var name_=fact.name
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var end=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<end:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body)
	if frm.chosen!=sid:frm.school_buttons[sid].pressed.emit()
	frm.body_buttons[0].pressed.emit();frm.name_input.text="修习新生";frm.name_input.text_changed.emit("修习新生")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and Role.opening_mode(ui.profile)=="adventure" and disk().profile.created_role.school_id==sid and ui.profile.level==13,"actual formal new adventure"):done();return
	# No level/XP/gear tuning: default 13→15 requires five genuine regular wins.
	var n=1 if sid==3 else 5
	for i in n:
		if not ck(await earn(),"actual ordinary earned victory "+str(i+1)):done();return
	if not ck(int(disk().profile.gold)==72*n and int(disk().profile.level)>=fact.level and click("本门修习"),"earned legal level and silver, real HUD course entrance"):done();return
	var pg=null
	for node in ui.body.find_children("*","Control",true,false):
		if node.has_method("tree_point"):pg=node;break
	if pg==null:
		ck(false,"actual school training page did not open");done();return
	if not ck(pg.model.rows.has(id) and pg.model.rows.has(old) and pg.board.texture!=null and pg.tabs.has(id) and pg.tabs[id].icon!=null,"new original skill icon and original board: "+str(pg.model.rows.keys())+" / "+str(pg.board_nodes.keys())):done();return
	var native_slot=sid==3 # Other two original slot rows explicitly (0,0).
	if not ck(pg.board_nodes.has(id)==native_slot,"original slot exists only for verified coordinates; no invented overlay"):done();return
	var initial_gold=int(disk().profile.gold);var initial_save=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click(name_) and pg.pick==id and pg.board.texture==pg.skin_for("Skill_%d-%dBG"%[sid,fact.page]),"select actual original page and icon for branch"):done();return
	if not ck((pg.board_nodes[id].visible and pg.skill_node==pg.board_nodes[id]) if native_slot else (pg.skill_node==null and pg.board_caption.text.contains("原槽未标定")),"verified original coordinates or explicitly unlocated"):done();return
	if fact.pre!="":
		if not ck(pg.btn.disabled and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and initial_save==FileAccess.get_file_as_bytes(SLOT),"actual learn button locked until preceding skill"):done();return
		if not ck(click(pg.model.rows[old].name) and preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.martial_lessons.known.has(old),"pay legitimate predecessor first"):done();return
		initial_gold=int(disk().profile.gold)
	if not ck(click(name_) and preload("res://tests/school_ui_actions.gd").inspect(ui) and disk().profile.gold==initial_gold,"inspect quote without debit"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.martial_lessons.known.has(id) and int(disk().profile.gold)==initial_gold-int(pg.model.cfg.fees[id]),"real one-charge new spell, learned on true profile"):done();return
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host() and ui.profile.martial_lessons.known.has(id) and click("进入斗法"),"cold actual ordinary battle with learned branch"):done();return
	if not ck(id in ui.sim.units.hero1.skills and not id in ui.sim.units.hero2.skills,"only authentic named owner can cast new spell"):done();return
	var casted=false;var steps=0
	while not casted and steps<100 and ui.sim.result=="":
		steps+=1
		if not await active():continue
		var who=ui.sim.actor
		if who.begins_with("enemy"):ui.auto_t.timeout.emit();continue
		if who!="hero1":
			if not click("防御"):ck(false,"real other actor guard");break
			continue
		var hud=ui.stage.get_node("BattleHUD")
		if not ck(click("法术") and click(name_+"　·　"+str(fact.mp)+" 法力") and hud.chosen==id,"real combat skill list and selection"):break
		var mp=ui.sim.units.hero1.mp;var a=ui.sim.units.enemy1.hp;var b=ui.sim.units.enemy2.hp
		if sid==3:ui.sim.rng.seed=source_seed() # deterministic test seed only, actual 70% source probability
		ui.stage.target_picked.emit("enemy2")
		if not ck(ui.sim.units.hero1.mp==mp-fact.mp,"real action consumes original MP"):break
		var d1=a-ui.sim.units.enemy1.hp;var d2=b-ui.sim.units.enemy2.hp
		if sid==3:
			ck(d1==0 and d2==0 and int(ui.sim.units.enemy1.get("shura_sleep",0))>0 and int(ui.sim.units.enemy2.get("shura_sleep",0))>0,"actual enemies sleeping, no invented damage")
		else:ck(d1==0 and d2>0,"actual chosen single foe damage only")
		evidence={"school":sid,"id":id,"earned_wins":n,"actual_level":int(saved.level),"silver":int(saved.gold),"mp":fact.mp,"hp_delta":[d1,d2],"sleep_left":[ui.sim.units.enemy1.get("shura_sleep",0),ui.sim.units.enemy2.get("shura_sleep",0)]}
		casted=true
	ck(casted,"actual use after real learning and cold save")
	# Let existing real presentation complete; no fake result or modified HP.
	await create_timer(2.2).timeout
	click("返回地图");await process_frame;await process_frame
	done()
