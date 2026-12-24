extends "res://tests/trio_followup_host.gd"
const Passive=preload("res://game/wangyue_opening.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("WANGYUE_OPENING_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-wangyue-opening-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated new real slot"):done();return
	# Preserve the true Lv30 gate, use an explicitly accelerated test-only
	# experience threshold; every level and silver still earned in battle.
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":10}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[5].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="望月射影";frm.name_input.text_changed.emit("望月射影")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"real adventure start"):done();return
	for i in 4:
		if not ck(await earn(),"real natural ordinary victory "+str(i+1)):done();return
	if not ck(ui.profile.level>=30 and ui.profile.gold==288 and click("本门修习"),"earned level from accelerated XP only and real silver"):done();return
	var pg=page();var id=Passive.ID
	if not ck(pg!=null and pg.model.rows.has(id) and pg.tabs[id].icon!=null and pg.board.texture!=null and not pg.board_nodes.has(id),"actual source icon/tree with unknown slot fallback"):done();return
	if not ck(click(Passive.FACT.name) and pg.btn.disabled and not preload("res://tests/school_ui_actions.gd").can_buy(ui),"actual prerequisite gate"):done();return
	if not ck(learn_ui(pg,"501001") and learn_ui(pg,id),"actual legitimate payment and learning"):done();return
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host(),"actual cold saved owner"):done();return
	if not ck(click("进入斗法"),"true map ordinary battle"):done();return
	var s=ui.sim;var summary=s.opening_summary
	if not ck(summary.get("targets",0)==2 and summary.hits.size()==2 and summary.stars==0,"original starter and two real local targets before round one"):done();return
	var e=[]
	for hit in summary.hits:
		var u=s.units[hit.id];var delta=u.max_hp-u.hp;e.append(delta)
		ck(delta>0 and delta<=60 and delta==hit.hp_loss,"actual battle screen HP already reduced")
	var hud=ui.stage.get_node("BattleHUD")
	ck(hud.summary.text.contains("含沙射影") and s.take_opening_events().is_empty(),"actual UI truthful entry receipt consumed once")
	var hp=s.units.enemy1.hp;ui.refresh_battle();ck(s.units.enemy1.hp==hp,"real HUD refresh no extra opening")
	if not ck(await hero_turn(),"real first owner action"):done();return
	ck(not id in s.units.hero1.skills and not s.actions().any(func(a):return a.id==id) and s.targets(id).is_empty(),"passive is not an active duplicate skill")
	evidence={"level":saved.level,"silver":saved.gold,"wins":4,"stars":summary.stars,"targets":summary.targets,"hp_loss":e,"isolated_level_xp":10}
	if not ck(click("自动 / 手动"),"actual default auto to settle"):done();return
	var t=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.timeout.emit();await process_frame
	await process_frame
	ck(s.result=="win" and disk().profile.wins==saved.wins+1 and int(disk().profile.gold)==int(saved.gold)+72,"ordinary actual victory reward exactly once")
	ui.refresh_battle();ck(int(disk().profile.gold)==int(saved.gold)+72,"duplicate refresh does not reward twice")
	click("返回地图");done()
