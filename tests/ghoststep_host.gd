extends "res://tests/school_support_host.gd"
const Ghost=preload("res://game/ghoststep.gd")
const Sim=preload("res://game/battle_sim.gd")
const Jump=preload("res://world/jump_catalog.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("GHOSTSTEP_HOST "+JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func move_measure(w,target:Vector2i)->Dictionary:
	var start=w._feet;var origin=w._cell
	if not w.move_to_cell(target,false,true) or w._route.is_empty():return {}
	var route=w._route.duplicate();var frames=0
	w._process(.05);frames+=1
	var first=start.distance_to(w._feet);var cadence=w._actor.walk_rate if is_instance_valid(w._actor) else 0.
	while not w._route.is_empty() and frames<2000:
		w._process(.05);frames+=1
	return {"first":first,"frames":frames,"route":route,"origin":origin,"target":w._cell,"cadence":cadence}
func find_goal(w)->Vector2i:
	for r in range(6,2,-1):
		for d in w.DIRS:
			var p=w._cell+d*r
			if w.is_reachable_cell(p):return p
	return Vector2i(-1,-1)
func choose_jump(w,cat)->Vector2i:
	for r in range(3,0,-1):
		for d in w.DIRS:
			var pt=w._cell+d*r
			if cat.path(w,pt).ok:return pt
	return Vector2i(-1,-1)
func jump_test(w,cat,target:Vector2i)->Dictionary:
	if not w.jump_to_cell(target):return {}
	var r=w.jump_status().duplicate(true);var frames=0
	while w.is_jumping() and frames<500:
		w._process(.05);frames+=1
	r["test_frames"]=frames;r["landed"]=w.jump_status().get("landed",false);return r
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-ghoststep-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal avatar"):done();return
	# Accelerate only the flat test XP threshold; keep real Lv70, school,
	# prerequisite and tuition. No injected known skill or battle result.
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source and normal creation"):done();return
	var frm=form(ui.body);frm.school_buttons[6].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="鬼影真修";frm.name_input.text_changed.emit("鬼影真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and ui.world_view.walk_speed()==190.,"actual real Luocha avatar before learning"):done();return
	var model=ui.book.combat_school_advanced[6]
	if not ck(model.rows.has(Ghost.ID) and model.rows[Ghost.ID].source_map_pct==50 and model.rows[Ghost.ID].world_passive and model.rows[Ghost.ID].level==70 and model.rows[Ghost.ID].prerequisite=="600007","actual original 50% row, Lv70 and true Baiying prerequisite: "+model.ghoststep.error):done();return
	if not ck(await earn() and ui.profile.level==58 and ui.profile.gold==72 and click("本门修习"),"first actual original normal victory, isolated fast XP, still below level70"):done();return
	var pg=support_page()
	if not ck(pg!=null and pg.tabs[Ghost.ID].icon!=null and pg.board_nodes.has(Ghost.ID) and click("鬼影步") and pg.skill_node.visible and pg.btn.disabled,"actual original icon/position and Lv70 gate"):done();return
	for id in ["600008","600005","600007"]:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual paid prerequisite "+id):done();return
	if not ck(click("鬼影步") and pg.btn.disabled and pg.model.check(ui.profile,Ghost.ID).message.contains("70"),"true learned prerequisite still not sufficient under Lv70"):done();return
	if not ck(click("返回探索") and await earn() and ui.profile.level>=70 and ui.profile.gold>=25 and ui.world_view.ghoststep_pct()==0,"second actual ordinary win earns level and fee; no automatic skill"):done();return
	var before=Sim.new().setup(ui.book);before.start(ui.profile.duplicate(true),42)
	var spd=before.units.hero1.spd;var old=ui.profile.duplicate(true)
	var w=ui.world_view;var start=w._cell;var target=find_goal(w)
	if not ck(target.x>=0,"real route to compare at same level/gear/position"):done();return
	var slow=move_measure(w,target)
	if not ck(not slow.is_empty() and is_equal_approx(slow.first,9.5) and slow.target==target,"actual baseline stride 190px/sec and legal route"):done();return
	move_measure(w,start)
	var jump=Jump.new();var jt=Vector2i(-1,-1);var jump_before={}
	if jump.open(ui.source):
		jt=choose_jump(w,jump)
		if jt.x>=0:
			jump_before=jump_test(w,jump,jt);move_measure(w,start)
	if not ck(not jump_before.is_empty() and jump_before.landed,"actual original jump before skill"):done();return
	if not ck(click("本门修习"),"real original skill learning page again"):done();return
	pg=support_page()
	if not ck(click("鬼影步") and not pg.btn.disabled and pg.model.cfg.fees[Ghost.ID]==25,"actual Lv70 prerequisite and source verified local25 tuition"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	preload("res://tests/school_ui_actions.gd").pay(ui)
	ck(not disk().profile.martial_lessons.known.has(Ghost.ID) and ui.profile.gold==old.gold,"learn write failure does not grant passive or debit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	if not ck(study_label(pg,Ghost.ID,Ghost.FACT.name) and disk().profile.martial_lessons.known[Ghost.ID]==1 and disk().profile.gold==old.gold-25,"actual one paid original Lv70 learning receipt"):done();return
	pg.lesson(Ghost.ID);ck(pg.btn.disabled and not pg.model.check(ui.profile,Ghost.ID).ok,"only one original stage, cannot double-buy")
	if not ck(click("返回探索") and ui.world_view._cell==start and ui.world_view.ghoststep_pct()==50 and is_equal_approx(ui.world_view.walk_speed(),285.),"same formal role and position, permanent +50% immediately active"):done();return
	w=ui.world_view;var fast=move_measure(w,target)
	if not ck(fast.target==target and fast.route==slow.route and is_equal_approx(fast.first,14.25) and fast.frames<slow.frames and fast.route.size()>0 and is_equal_approx(slow.cadence,1.) and is_equal_approx(fast.cadence,1.5),"same actual legal route, exact 1.5 ratio, shorter traversal"):done();return
	move_measure(w,start)
	var jump_after=jump_test(w,jump,jt)
	if not ck(jump_after.landed and jump_after.test_frames==jump_before.test_frames and jump_after.source==jump_before.source,"same original jump clip and elapsed frame count, not accelerated"):done();return
	move_measure(w,start)
	w.leader_next()
	if not ck(w.ghoststep_pct()==0 and w.walk_speed()==190.,"other displayed avatar cannot borrow learned person's passive"):done();return
	w.leader_next();ck(w.ghoststep_pct()==50,"actual owner restores speed")
	var ov=FileAccess.open(Ghost.LOCAL,FileAccess.WRITE);ov.store_string('{"enabled":false}');ov.close();w.refresh_ghoststep()
	ck(w.ghoststep_pct()==0 and ui.profile.martial_lessons.known[Ghost.ID]==1,"changed local toggle disables effect without deleting learning")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ghost.LOCAL));w.refresh_ghoststep()
	ck(w.ghoststep_pct()==50,"actual admitted settings re-enable")
	print("GHOSTSTEP_WALK_RESULT ",JSON.stringify({"first_before":slow.first,"first_after":fast.first,"path_size":fast.route.size(),"frames_before":slow.frames,"frames_after":fast.frames,"walk_cadence":fast.cadence,"jump_frames":jump_after.test_frames}))
	var cold_ok=await reload_host()
	if not cold_ok:
		var end=Time.get_ticks_msec()+150000
		while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<end:await process_frame
		if ui.screen!="world":
			for b in ui.body.find_children("*","Button",true,false):
				if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();break
		await process_frame;await process_frame
		cold_ok=ui.screen=="world"
	if not ck(cold_ok and ui.world_view.ghoststep_pct()==50 and disk().profile.martial_lessons.known[Ghost.ID]==1,"cold resume permanent verified learned row"):done();return
	w=ui.world_view
	# Actual existing automated patrol uses same path loop. Stop before combat.
	var c=ui.local_auto_patrol;var was_wins=ui.profile.wins
	c.button.pressed.emit()
	if not ck(c.active and c.mode=="walking" and w.walk_speed()==285.,"original auto patrol starts legal boosted movement"):done();return
	t=Time.get_ticks_msec()+15000
	while c.active and c.total_steps<1 and Time.get_ticks_msec()<t:await process_frame
	if not ck(c.active and c.total_steps>=1 and ui.screen=="world","actual automatic step without battle"):done();return
	c.button.pressed.emit()
	if not ck(not c.active and ui.profile.wins==was_wins,"manual stop still stops patrol before reward"):done();return
	if not ck(click("进入斗法") and not ui.sim._school_rows.has(Ghost.ID) and not Ghost.ID in ui.sim.units.hero1.skills and ui.sim.units.hero1.spd==spd,"real battle stats and active skills unchanged at identical level/gear"):done();return
	evidence={"source_level":Ghost.FACT.level,"level_after_two_real_wins":old.level,"local_fee":25,"first_step_before":slow.first,"first_step_after":fast.first,"frames_before":slow.frames,"frames_after":fast.frames,"source_jump_frames":jump_after.test_frames,"actual_battle_spd":spd,"ordinary_wins":was_wins,"cold_learned":true}
	done()
