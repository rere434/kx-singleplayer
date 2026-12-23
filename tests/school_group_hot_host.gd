extends "res://tests/school_recovery_host.gd"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("GROUP_HOT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+120000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:
		printerr("COLD_SCAN ",ui.scan_result," / ",ui.block_save);return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func wait_act()->bool:
	var until=Time.get_ticks_msec()+20000
	while ui.screen=="battle" and ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		if not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func wound_two(s)->bool:
	var stop=Time.get_ticks_msec()+150000
	while s.result=="" and Time.get_ticks_msec()<stop:
		if not await wait_act():return false
		var needy=[]
		for id in ["hero2","pet1"]:
			var u=s.units[id]
			if u.hp<=0:return false
			if u.max_hp-u.hp<mini(100,2*roundi(u.max_hp*.1)):needy.append(id)
		if needy.is_empty():return true
		var ev=s.act("attack",needy[0]) if s.actor.begins_with("enemy") else s.act("defend",s.actor)
		if not ev.ok:return false
		ui.handle_turn(ev)
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-group-hot-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated genuine slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+120000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"original source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[2].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="甘露真修";frm.name_input.text_changed.emit("甘露真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new formal role"):done();return
	for i in 2:
		if not ck(await earn(),"actual ordinary win "+str(i+1)):done();return
	if not ck(ui.profile.level==103 and ui.profile.gold==144 and click("本门修习"),"ordinary XP and silver"):done();return
	var pg=support_page();var id=R.GROUP_HOT
	if not ck(pg!=null and pg.tabs.has(id) and pg.tabs[id].icon!=null and click("九天甘露术") and pg.btn.disabled,"original actual source icon and prerequisite"):done();return
	for k in ["200022","200020",R.HOT,id]:
		if not ck(study_label(pg,k,"治疗系" if k=="200022" else str(pg.model.rows[k].name)),"actual paid "+k):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host(),"actual cold legitimate skills"):done();return
	await verify_battle(save)
func verify_battle(save:Dictionary)->void:
	var id=R.GROUP_HOT
	ui.home();var original=FileAccess.get_file_as_bytes(SLOT)
	if not ck(enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(x):return ui.stage.loaded.get(x,false)),"three actual source opponents, no awards"):done();return
	var s=ui.sim;var u=s.units.hero1;var v=s.units.hero2;var pet=s.units.pet1
	if not ck(await wound_two(s) and await drive_to("hero1"),"real enemy attacks wound both allies without touching stats: "+str([v.hp,v.max_hp,pet.hp,pet.max_hp,s.actor,s.result])):done();return
	var start={};var count={};var total={};var wanted={};var touched=["hero2","pet1"];var mp=u.mp
	for k in touched:
		var x=s.units[k];start[k]=x.hp;wanted[k]=mini(int(x.max_hp-x.hp),2*roundi(x.max_hp*.1))
	if not ck(action("九天甘露术　·　192 法力",id,"pet1") and u.mp==mp-192,"actual original group skill chosen"):done();return
	for k in touched:
		var x=s.units[k];var st=Support.state(x,id)
		if not ck(not st.is_empty() and int(st.percent)==10,"actual separate group state on "+k):done();return
		count[k]=2-int(st.turns);total[k]=x.hp-start[k]
	if not ck(Support.state(s.units.hero1,id).is_empty(),"third living party member not chosen"):done();return
	var time=Time.get_ticks_msec()+180000
	while (not Support.state(pet,id).is_empty() or not Support.state(v,id).is_empty()) and s.result=="" and Time.get_ticks_msec()<time:
		if not await wait_act():break
		var ev=s.act("defend",s.actor);if not ev.ok:break
		for e in ev.events:
			if e.kind=="heal" and e.skill==id and e.get("phase","")=="tick":
				if e.target not in touched:ck(false,"unexpected recipient");done();return
				count[e.target]+=1;total[e.target]+=int(e.amount)
		ui.handle_turn(ev)
	if not ck(count.pet1==2 and count.hero2==2 and total==wanted and pet.hp-start.pet1==wanted.pet1 and v.hp-start.hero2==wanted.hero2 and Support.state(pet,id).is_empty() and Support.state(v,id).is_empty(),"two actual independent recipient turns each, exact healing and expiry"):done();return
	evidence={"actual_healing":total,"actual_counts":count,"pre_heal":start,"actual_target_models":[v.source_appearance,pet.source_appearance],"silver":save.gold,"level":save.level,"wins":save.wins,"isolated_level_xp":1}
	await create_timer(2.4).timeout
	ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==original,"unawarded scene no formal save mutation")
	done()
