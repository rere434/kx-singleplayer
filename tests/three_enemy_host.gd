extends "res://tests/wild_drill_host.gd"
## Actual source root, real earned/learned local skill and real world→fight host.
## Uses an isolated level_xp=5 tuning override only to shorten level gate acquisition.
const EnemyIDs=["enemy1","enemy2","enemy3"]
func finish():
	if is_instance_valid(ui):ui.free()
	print("THREE_ENEMY ",JSON.stringify({"passed":passed,"errors":failures,"observed":measures,"scope":"native Godot 4.6 headless, original terrain/bodies, manual GUI input; QA-only level XP=5, other rewards and battle values unchanged"}));quit(0 if failures.is_empty() else 1)
func ready(g):
	var until=Time.get_ticks_msec()+50000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<until:await process_frame
	await process_frame
	return g
func trio():
	var g=await gate()
	if g==null:return null
	g.formation.select(1);g.formation.item_selected.emit(1)
	return await ready(g)
func choose_slot(s):
	var pos=ui.stage._chest(s)
	var me=InputEventMouseButton.new();me.button_index=MOUSE_BUTTON_LEFT;me.pressed=true;me.position=pos;ui.stage._gui_input(me)
func hp3():
	return EnemyIDs.map(func(id):return int(ui.sim.units[id].hp))
func enemy_ids():
	return ui.sim.units.values().filter(func(u):return u.side=="enemy").map(func(u):return u.id)
func open_three():
	var g=await trio()
	return g!=null and g.plan.phase=="ready" and g.plan.ids.size()==3 and await walk_to(g) and click("开始本图斗法") and ui.screen=="battle"
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-triple-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated test slot"):finish();return
	var cfg=FileAccess.open("user://rules.local.json",FileAccess.WRITE);cfg.store_string('{"level_xp":5}');cfg.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and ui.book.values.level_xp==5 and ui.book.values.reward_gold==72 and click("创建人物 · 选择原生幻兽") and click("禅宗") and click("男修 · 0003"),"real new character and production rules except explicit QA leveling"):finish();return
	var form=view(ui.body,"created");form.name_input.text="三阵行者";form.name_input.text_changed.emit("三阵行者")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存"),"named saved role"):finish();return
	var wins=0
	while int(ui.profile.level)<31 and wins<6:
		if not ck(click("进入斗法") and enemy_ids()==["enemy1","enemy2"] and not ui.sim.units.has("enemy3") and await auto_win() and click("返回地图"),"earn level and money in unmodified two-enemy ordinary world combat"):finish();return
		wins+=1
	if not ck(ui.profile.level>=31 and ui.profile.gold>=102 and click("本门修习") and click("横扫千军") and preload("res://tests/school_ui_actions.gd").pay(ui),"paid original school grade I"):finish();return
	for i in [2,3,4]:
		if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.martial_lessons.known["400028"]==i,"paid and persisted school grade "+str(i)):finish();return
	if not ck(click("返回探索") and await reload_host() and ui.profile.martial_lessons.known["400028"]==4 and choose_map("5topure05-01"),"cold-load actual trained role to complete source cave"):finish();return
	var cash=int(ui.profile.gold);var wins0=int(ui.profile.wins)
	var g=await gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.ids.size()==2 and g.formation.selected==0,"old default remains two"):finish();return
	g.formation.select(1);g.formation.item_selected.emit(1)
	if not ck(not g.can_start() and g.fight.disabled,"changing formation invalidates previous commitment"):finish();return
	g=await ready(g)
	if not ck(g.plan.phase=="ready" and g.plan.ids.size()==3 and g.plan.looks.size()==3 and g.plan.probe.decoded==103,"complete native cave, third verified source species"):finish();return
	var distinct={}
	for i in 3:
		var row=g.plan.pool.rows[g.plan.ids[i]]
		distinct[g.plan.looks[i]]=true
		ck(row.actions.size()==7 and g.plan.verified_monsters[row.type_id].has(row.name),"exact source species, DDS and seven genuine actions "+row.type_id)
	if not ck(distinct.size()==3 and await walk_to(g),"three *distinct* native bodies and actual walk"):finish();return
	opts({"allow_three_enemies":false})
	if not ck(click("开始本图斗法") and ui.screen=="world" and g.plan.phase=="failed" and int(disk().profile.gold)==cash,"disable policy after verification: no stale entry, no award"):finish();return
	g.close();await process_frame;g=await gate()
	ck(g!=null and g.formation.is_item_disabled(1) and g.plan.ids.size()==2,"disabled optional challenge leaves ordinary default available")
	g.close();await process_frame;opts({"allow_three_enemies":true})
	if not ck(await open_three() and enemy_ids()==EnemyIDs and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.stage.loaded.enemy3 and ui.stage.scenery.id=="6010" and ui.stage.scenery.paired and ui.stage.diagnostics().original_stage and ui.stage.get_node("BattleHUD").wild_capture==null,"true third model/HP/order in original crystal cave: not fixture, unlicensed capture unavailable"):finish();return
	await process_frame;await process_frame
	var first=ui.stage._foot("enemy1");var second=ui.stage._foot("enemy2");var third=ui.stage._foot("enemy3")
	ck(first.distance_to(second)>ui.stage._height("enemy1")*.8 and second.distance_to(third)>ui.stage._height("enemy3")*.8 and first.distance_to(third)>ui.stage._height("enemy1")*.8,"separate readable target seats")
	var actor_names=[];for id in EnemyIDs:actor_names.append([id,ui.sim.units[id].source_type,ui.stage.actor_sources[id],ui.sim.units[id].name])
	if not ck(await wait_for_owner() and click("普攻") and ui.stage.legal==EnemyIDs and ui.stage._target_at(ui.stage._chest("enemy3"))=="enemy3","third enemy targeted via actual arena hit test"):finish();return
	var h0=hp3();choose_slot("enemy3");var h1=hp3()
	if not ck(h1[0]==h0[0] and h1[1]==h0[1] and h1[2]<h0[2],"normal attack changes only third enemy HP"):finish();return
	if not ck(click("返回地图") and int(ui.profile.gold)==cash and int(ui.profile.wins)==wins0 and int(disk().profile.gold)==cash,"unfinished challenge exit gives no reward"):finish();return
	if not ck(await open_three() and await wait_for_owner(),"fresh legitimate three-enemy fight; no HP or turn fixture"):finish();return
	var row:Dictionary=ui.sim._skill("400028");var mp=int(ui.sim.units.hero1.mp);h0=hp3();var state=ui.sim.rng.state
	var expected={}
	for id in ["enemy3","enemy1","enemy2"]:
		expected[id]=maxi(1,roundi(ui.sim._damage(ui.sim.units.hero1,ui.sim.units[id],1.)*row.percent*.01))
	ui.sim.rng.state=state
	if not ck(row.rank==4 and row.targets==3 and click("法术") and click("横扫千军　·　"+str(row.cost)+" 法力") and ui.stage.legal==EnemyIDs,"real learned IV sweep covers all three"):finish();return
	choose_slot("enemy3");h1=hp3();var loss={}
	for i in 3:loss[EnemyIDs[i]]=h0[i]-h1[i]
	if not ck(loss==expected and mp-int(ui.sim.units.hero1.mp)==int(row.cost) and ui.stage.toast.contains("4阶"),"applied exactly one calculated hit per living enemy, one source MP charge"):finish();return
	measures={"rank":row.rank,"targets":row.targets,"damage":loss,"mp":row.cost,"enemies":actor_names,"selected":"enemy3","scenery":ui.stage.scenery.id,"pre_wins":wins0}
	if not ck(await auto_win() and int(disk().profile.wins)==wins0+1 and int(disk().profile.gold)==cash+72 and ui.sim.battle_id in disk().profile.claimed,"fully won trio pays just one normal battle reward"):finish();return
	var earned=disk().profile
	ui.refresh_battle()
	if not ck(Trial.same_data(disk().profile,earned) and click("返回地图") and await reload_host() and ui.world_view.state().map=="5topure05-01" and int(ui.profile.gold)==cash+72,"duplicate refresh no pay, native cave return + cold reload"):finish();return
	if not ck(await open_three(),"new challenge at actual reachable point"):finish();return
	var attempts=0
	while ui.sim.result=="" and attempts<1000:
		attempts+=1
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		else:ui.pick_battle_command("defend")
		await process_frame
	if not ck(ui.sim.result=="lose" and int(disk().profile.gold)==cash+72 and int(disk().profile.wins)==wins0+1 and click("返回地图"),"all allies defend to real defeat; no reward, return map"):finish();return
	if not ck(click("进入斗法") and enemy_ids()==["enemy1","enemy2"] and ui.sim.units.enemy1.source_type=="300110" and ui.sim.units.enemy2.source_type=="422900" and click("返回地图"),"ordinary cave pair still unchanged after triple wins and loss"):finish();return
	measures.added_gold=72;measures.defeat_turns=attempts
	finish()
