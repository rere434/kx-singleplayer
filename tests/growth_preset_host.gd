extends "res://tests/three_schools_host.gd"
## One new named character, ordinary battles and real persisted UI choices. No manual XP/gold grants.
func point_panel():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("人物配点"):return null
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_method("_presets"):return n
	return null
func compare_first_hit(p:Dictionary)->Dictionary:
	# Replaying the two actual save states with the same combat seed isolates the effect of the chosen plan.
	var s=preload("res://game/battle_sim.gd").new().setup(ui.book);s.start(p,179)
	for i in 35:
		if s.actor=="hero1":
			var hp=s.units.enemy1.hp;s.act("attack","enemy1")
			return {"atk":s.units.hero1.atk,"ally2":s.units.hero2.atk,"hit":hp-s.units.enemy1.hp}
		if not s.act("defend",s.actor).ok:break
	return {}
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-m12-growth-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"empty isolated home"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"live scanner, new role"):done();return
	var f=form(ui.body);if f==null:ck(false,"form");done();return
	if f.chosen!=1:f.school_buttons[1].pressed.emit()
	f.body_buttons[1].pressed.emit();f.name_input.text="蜀山青竹";f.name_input.text_changed.emit("蜀山青竹")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world","start on map"):done();return
	var g=ui.book.hero_training;var birth=disk().profile
	if not ck(g.status(birth).enabled and g.status(birth).mode=="auto" and g.status(birth).school==1 and g.bonus(birth)==[0,0,0,0,0],"real birth uses own school by default, no retroactive lower-level bonuses"):done();return
	var pg=point_panel()
	if not ck(pg!=null and pg.school.disabled and pg.identity.text.begins_with("蜀山青竹") and pg.portrait.visible,"bound school, actual named male character"):done();return
	pg.modes.select(1);pg.modes.item_selected.emit(1)
	if not ck(click("预览切换") and click("确认 · 写入存档") and disk().profile.hero_training.mode=="manual" and click("返回人物装备") and click("返回探索"),"switch manual before earning points"):done();return
	var turns=[]
	for i in 3:
		if not ck(click("进入斗法") and click("自动 / 手动"),"enter ordinary battle "+str(i+1)):done();return
		var count=0;t=Time.get_ticks_msec()+45000
		while ui.sim.result=="" and count<1500 and Time.get_ticks_msec()<t:ui.auto_t.timeout.emit();count+=1;await process_frame
		if not ck(ui.sim.result=="win" and int(disk().profile.wins)==i+1 and click("返回地图"),"real victory "+str(i+1)):done();return
		turns.append(count)
	pg=point_panel();var before=disk().profile
	if not ck(pg!=null and pg.live.reserve==2 and before.level==14 and before.xp==35 and before.gold==216 and pg.preset_grid.get_child_count()==5,"three wins earned 14th level, 2 free points, five real Shushan plans"):done();return
	if not ck(click("全攻型") and pg.quoted.view.alloc==[0,0,2,0,0] and pg.live.reserve==2 and disk().profile==before and click("取消") and disk().profile==before,"real plan preview and cancel do not write"):done();return
	if not ck(click("全攻型") and click("确认 · 写入存档") and not click("确认 · 写入存档") and not click("全攻型"),"actual commit once, no points left for double-spend"):done();return
	var after=disk().profile
	ck(g._arr(after.hero_training.alloc)==[0,0,2,0,0] and after.gold==before.gold and after.xp==before.xp and g.status(after).fixed==g.status(before).fixed,"two free points to attack, fixed points and currency unchanged")
	var v1=compare_first_hit(before);var v2=compare_first_hit(after)
	if not ck(not v1.is_empty() and not v2.is_empty() and v2.atk>v1.atk and v2.hit>v1.hit and v2.ally2==v1.ally2,"same combat seed and first actual basic hit: stronger only after confirming plan"):done();return
	if not ck(click("返回人物装备") and click("返回探索") and await reload_host() and click("进入斗法") and ui.sim.units.hero1.atk==v2.atk and ui.sim.units.hero1.source_appearance=="player_0003","real cold load keeps male hero and exact new ATK in next ordinary fight"):done();return
	evidence={"school":"蜀山","scheme":103,"hero":"蜀山青竹","normal_wins":turns,"level":int(after.level),"xp":int(after.xp),"silver":int(after.gold),"free_to_attack":2,"before":v1,"after":v2,"next_live_atk":ui.sim.units.hero1.atk}
	var hit_live=false
	for step in 30:
		if ui.sim.result!="":break
		if not await active():continue
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit();continue
		if ui.sim.actor!="hero1":
			if not click("防御"):break
			continue
		var hp=int(ui.sim.units.enemy1.hp)
		if not click("普攻"):break
		ui.stage.target_picked.emit("enemy1")
		var loss=hp-int(ui.sim.units.enemy1.hp);hit_live=loss>0;evidence.next_live_basic_loss=loss;break
	ck(hit_live,"player clicked normal Attack and target after relaunch")
	await create_timer(2.1).timeout;click("返回地图");await process_frame;done()
