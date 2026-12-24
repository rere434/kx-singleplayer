extends "res://tests/journey_ui.gd"
const M=preload("res://game/school_training.gd")
var evidence={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func active()->bool:
	if ui.sim.result!="" or ui.screen!="battle":return false
	# Let the actual cast-complete deadline pass without patching the guard variable.
	var hud=ui.stage.get_node("BattleHUD")
	if hud.cast_lock:
		var t=Time.get_ticks_msec()+1200
		while hud.cast_lock and Time.get_ticks_msec()<t:await process_frame
	return not hud.cast_lock
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-school-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated blank slot"):done();return
	if not ck(await start_host() and ui.scan_result.school_training.ok and ui.profile.gold==0 and ui.profile.wins==0,"live resource scan and new 0-silver compatibility character"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("蓬莱法术") and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and not ui.profile.has(M.KEY),"actual new player cannot spend absent money"):done();return
	if not ck(click("返回背包") and click("返回探索") and click("进入斗法") and click("自动 / 手动"),"normal fight entered, no fabricated reward"):done();return
	var t=Time.get_ticks_msec()+45000;var turns=0
	while ui.sim.result=="" and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and ui.profile.gold==72 and ui.profile.wins==1 and click("返回地图"),"earned first 72 silver"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("蓬莱法术") and click("治疗系") and preload("res://tests/school_ui_actions.gd").inspect(ui) and not disk().profile.has(M.KEY) and disk().profile.gold==72,"actual school displayed quote re-selection is read-only"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and disk().profile.gold==60 and disk().profile[M.KEY].known.has("200022"),"single charge 12 and real persisted heal on first hero"):done();return
	if not ck(click("辅助系") and preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.gold==40 and disk().profile[M.KEY].known.size()==2,"second cost20; real saved receipt"):done();return
	if not ck(click("返回背包") and click("返回探索") and await reload_host() and not ui.profile.has("created_role") and ui.profile[M.KEY].kind=="auditor" and click("进入斗法"),"restart, old character unchanged, return to actual ordinary fight"):done();return
	var cast_buff=false;var cast_heal=false;var waited=0
	while waited<55 and ui.sim.result=="" and not cast_heal:
		waited+=1
		if not await active():continue
		var who=str(ui.sim.actor)
		if who.begins_with("enemy"):ui.auto_t.timeout.emit();continue
		if who!="hero1":
			if not click("防御"):ck(false,"ally guard command live");break
			continue
		var hud=ui.stage.get_node("BattleHUD");var before=int(ui.sim.units.hero1.mp)
		if not cast_buff:
			if not ck(click("法术") and click("神兵护法　·　3 法力") and hud.chosen=="200005","live skills menu→buff"):break
			ui.stage.target_picked.emit("hero2")
			var has=[];for id in ui.sim.units:
				if int(ui.sim.units[id].get("penglai_guardians",0))>0:has.append(id)
			if not ck(ui.sim.units.hero1.mp==before-3 and has.size()==2,"accepted target → 2 actual buffed and mana -3"):break
			evidence.buff_targets=has;cast_buff=true;continue
		var patient="";var hp0=0
		for id in ["hero1","hero2","pet1","pet2"]:
			if ui.sim.units.has(id) and ui.sim.units[id].hp>0 and ui.sim.units[id].hp<ui.sim.units[id].max_hp:patient=id;hp0=int(ui.sim.units[id].hp);break
		if patient=="":
			if not click("防御"):ck(false,"wait for genuine injury without editing HP");break
			continue
		if not ck(click("法术") and click("先天愈伤术　·　2 法力") and hud.chosen=="200022","live skills menu→heal"):break
		ui.stage.target_picked.emit("enemy1")
		if not ck(ui.sim.actor=="hero1" and ui.sim.units.hero1.mp==before,"illegal enemy click does not charge or advance"):break
		ui.stage.target_picked.emit(patient)
		var after=int(ui.sim.units[patient].hp);var maxhp=int(ui.sim.units[patient].max_hp)
		if not ck(after==mini(maxhp,hp0+roundi(maxhp*.14)) and after>hp0 and ui.sim.units.hero1.mp==before-2,"actual enemy injury healed from board click; exact mana cost"):break
		evidence.heal={"target":patient,"hp_before":hp0,"hp_after":after,"max":maxhp};cast_heal=true
	ck(cast_buff and cast_heal,"both trained real skills used")
	# Let game-owned animation callbacks complete before detaching the live scene.
	await create_timer(2.1).timeout
	click("返回地图");await process_frame;await process_frame
	evidence.first_win_turns=turns;evidence.second_battle_steps=waited;evidence.remaining_silver=ui.profile.gold
	done()
