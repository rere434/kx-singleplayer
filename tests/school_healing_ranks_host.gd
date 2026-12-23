extends "res://tests/school_group_hot_host.gd"
const Healing=preload("res://game/school_healing_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_HEALING_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func wait_act()->bool:
	var t=Time.get_ticks_msec()+20000
	while ui.screen=="battle" and ui.sim.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.stop()
		if not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func grade(pg,id:String,tier:int)->bool:
	var label_="治疗系" if id=="200022" else "辅助系" if id=="200005" else str(pg.model.rows[id].name)
	if not click(label_) or pg.pick!=id:return false
	var before=int(disk().profile.gold);var fee=pg.model.tuition(id,tier)
	if not click("预览升阶" if tier>1 else "预览修习") or not click("确认升阶" if tier>1 else "确认修习"):return false
	var p=disk().profile
	return int(p.penglai_lessons.known.get(id,0))==tier and int(p.gold)==before-fee
func prepare_wounds(s,targets:Array,threshold:int=100)->bool:
	var t=Time.get_ticks_msec()+180000
	while s.result=="" and Time.get_ticks_msec()<t:
		if not await wait_act():return false
		var needed=[]
		for key in targets:
			var v=s.units[key]
			if v.hp<=0:return false
			if v.max_hp-v.hp<threshold:needed.append(key)
		if needed.is_empty():return true
		var ev=s.act("attack",needed[0]) if s.actor.begins_with("enemy") else s.act("defend",s.actor)
		if not ev.ok:return false
		ui.handle_turn(ev)
	return false
func fresh_arena()->bool:
	return enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)) and await hero_turn()
func return_noaward(before:PackedByteArray)->bool:
	await create_timer(2.4).timeout
	return click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before
func hot_receipts(id:String,targets:Array,tier:int,turns:int,pct:int,cap:int)->bool:
	var s=ui.sim
	if not await drive_to("hero1"):return false
	var u=s.units.hero1;var mp=u.mp;var row=s._skill(id);var before={};var counts={};var sums={};var expected={}
	for key in targets:
		var v=s.units[key];before[key]=v.hp
		var per=roundi(v.max_hp*.01*pct);if cap>0:per=mini(per,cap)
		expected[key]=mini(v.max_hp-v.hp,per*turns)
	if row.rank!=tier or not action(str(row.name)+"　·　"+str(row.cost)+" 法力",id,targets[0]) or u.mp!=mp-row.cost:return false
	for key in targets:
		var v=s.units[key];var st=Support.state(v,id)
		if st.is_empty() or int(st.rank)!=tier or st.source_body!=u.source_appearance:return false
		counts[key]=turns-int(st.turns);sums[key]=v.hp-before[key]
	var limit=Time.get_ticks_msec()+220000
	while s.result=="" and Time.get_ticks_msec()<limit:
		var has=false
		for key in targets:
			if not Support.state(s.units[key],id).is_empty():has=true
		if not has:break
		if not await wait_act():return false
		var ev=s.act("defend",s.actor);if not ev.ok:return false
		for e in ev.events:
			if e.kind=="heal" and e.skill==id and e.get("phase","")=="tick":
				if e.target not in targets or int(e.rank)!=tier or e.source_body!=u.source_appearance:return false
				counts[e.target]+=1;sums[e.target]+=int(e.amount)
		ui.handle_turn(ev)
	for key in targets:
		if counts[key]!=turns or sums[key]!=expected[key] or not Support.state(s.units[key],id).is_empty():return false
	evidence[id]={"rank":tier,"actual_counts":counts,"actual_HP":sums,"expected":expected}
	return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-healing-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated real formal slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[2].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="医道精修";frm.name_input.text_changed.emit("医道精修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new actual formal adventurer"):done();return
	for i in 4:
		if not ck(await earn(),"true ordinary natural wins "+str(i+1)):done();return
	if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"actual source skill level gates earned"):done();return
	var pg=support_page()
	if not ck(pg!=null and Healing.HEAL_IDS.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null),"true original source icons all five"):done();return
	for id in ["200022","200005"]:
		if not ck(grade(pg,id,1),"actual base course "+id):done();return
	for id in Healing.HEAL_IDS:
		var n=12 if id!="200083" else 5
		for tier in range(1,n+1):
			if not ck(grade(pg,id,tier),"actual individually paid "+id+"/"+str(tier)):done();return
		ck(pg.btn.disabled and pg.source_line.text.contains(str(n)),"real rank maximum or strict native conflict "+id)
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host(),"real cold saved rank chains"):done();return
	await verify_healing(save)
func verify_healing(save:Dictionary)->void:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_arena(),"original true no-award arena"):done();return
	var s=ui.sim;var u=s.units.hero1;var v=s.units.hero2
	if not ck(await prepare_wounds(s,["hero2"],100) and await drive_to("hero1"),"actual enemy wounds for XII instantaneous heal"):done();return
	var hp=v.hp;var mp=u.mp;var want=mini(v.max_hp-hp,mini(23000,roundi(v.max_hp*.75)))
	if not ck(action("灵血心诀　·　150 法力","200020","hero2") and u.mp==mp-150 and v.hp-hp==want and want>0,"actual rank XII immediate native damage recovery"):done();return
	evidence["200020"]={"rank":12,"actual_heal":want}
	if not ck(await drive_to("hero1"),"actual next own ward turn"):done();return
	mp=u.mp
	if not ck(action("天风护体　·　190 法力","200007","hero2") and u.mp==mp-190 and ["hero1","hero2","pet1"].all(func(k):return Support.state(s.units[k],"200007").get("rank",0)==12),"true ward XII clamped to current three alive allies"):done();return
	if not ck(await drive_to("enemy1") and not Support.state(v,"200007").is_empty(),"actual eligible enemy turn during ward"):done();return
	var rng=s.rng.state;var raw=s._damage(s.units.enemy1,v,1.);s.rng.state=rng;hp=v.hp
	var strike=s.act("attack","hero2");ui.handle_turn(strike)
	if not ck(strike.ok and hp-v.hp==mini(hp,roundi(raw*.75)),"actual XII direct incoming reduced exactly 25%, not double/invisible"):done();return
	evidence["200007"]={"rank":12,"raw":raw,"real_loss":hp-v.hp}
	if not ck(await return_noaward(before) and await fresh_arena(),"fresh actual fight, previous test no award"):done();return
	s=ui.sim
	if not ck(await prepare_wounds(s,["hero2"],100) and await hot_receipts("200024",["hero2"],12,5,28,3600),"real XII five individual turns with stored rank"):done();return
	if not ck(await return_noaward(before) and await fresh_arena(),"fresh actual original three opponents"):done();return
	s=ui.sim
	if not ck(await prepare_wounds(s,["hero2","pet1"],100) and await hot_receipts("200083",["pet1","hero2","hero1"],5,3,13,0),"real strict V group three targets and three recipient turns"):done();return
	if not ck(await return_noaward(before) and await fresh_arena(),"fresh actual corpse/revive test"):done();return
	s=ui.sim;u=s.units.hero1;v=s.units.hero2
	if not ck(await defeat_friendly("hero2") and await drive_to("hero1"),"actual opponents legally defeat companion without setting HP"):done();return
	var old_mana=v.mp;var look=v.source_appearance;mp=u.mp;var recovery=maxi(1,roundi(v.max_hp*.23))
	if not ck(action("召魂术　·　175 法力","200032","hero2") and u.mp==mp-175 and v.hp==recovery and v.mp==old_mana and v.source_appearance==look,"actual XII same original actor revived at 23%, no free mana"):done();return
	evidence["200032"]={"rank":12,"actual_revive":recovery,"same_body":look}
	ck(await return_noaward(before),"all four no-award actual fights leave formal bytes unchanged")
	evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold;evidence.isolated={"level_xp":1,"reward_gold":2000}
	done()
