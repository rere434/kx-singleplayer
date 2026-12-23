extends "res://tests/school_healing_ranks_host.gd"
const TL=preload("res://game/school_trap_lessons.gd")
const Traps=preload("res://game/school_traps.gd")
const Grid=preload("res://game/trap_grid.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_TRAPS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func grade_trap(pg,id:String,r:int)->bool:
	if not click(str(pg.model.rows[id].name)) or pg.pick!=id:return false
	var old=int(disk().profile.gold)
	var fee=int(pg.model.cfg.fees[id]) if r==1 else int(pg.model.rank_for(id).fee(id,r))
	if not click("预览修习" if r==1 else "预览升阶") or not click("确认修习" if r==1 else "确认升阶"):return false
	var p=disk().profile
	return int(p.martial_lessons.known.get(id,0))==r and int(p.gold)==old-fee
func failed_at(point:String,info={})->bool:
	printerr("TRAP_HOST_STEP ",point," ",JSON.stringify(info));return false
func try_trap(id:String)->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return failed_at("fresh_arena")
	# When the genuine hero wins initiative, fresh_arena may return before
	# the container reports its first layout. Wait for actual real pixels;
	# never treat the speculative (0,0) size as a clickable rendered grid.
	var until=Time.get_ticks_msec()+10000
	while (ui.stage.size.x<160 or ui.stage.size.y<120) and Time.get_ticks_msec()<until:
		ui.auto_t.stop();await process_frame
	if ui.stage.size.x<160 or ui.stage.size.y<120:return failed_at("actual stage layout",{"size":str(ui.stage.size)})
	var s=ui.sim;var h=s.units.hero1;var target=s.units.enemy1
	var legal=s.targets(id);var route=Grid.path(s.units,target.id,"hero2");var tile=""
	for c in route:
		if c in legal:tile=c;break
	if tile=="" or h.mp<s._skill(id).cost:return failed_at("legal",{"tile":tile,"route":route,"legal":legal,"mp":h.mp,"skill":s._skill(id)})
	var mp=h.mp;var hp=target.hp;var hud=ui.stage.get_node("BattleHUD")
	if not click("法术") or not click(str(s._skill(id).name)+"　·　"+str(s._skill(id).cost)+" 法力") or hud.chosen!=id:return failed_at("actual menu selection",{"chosen":hud.chosen,"mode":hud.modes,"lock":hud.cast_lock,"actions":s.actions().map(func(x):return x.id)})
	var hit_at=ui.stage._target_at(ui.stage._foot(tile))
	if hit_at!=tile or ui.stage._target_at(ui.stage._foot("enemy1"))!="":return failed_at("pixel target",{"wanted":tile,"got":hit_at,"enemy":ui.stage._target_at(ui.stage._foot("enemy1")),"stage":str(ui.stage.size),"legal":ui.stage.legal})
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=ui.stage._foot(tile)
	ui.stage._gui_input(ev)
	if not s.traps.has(tile) or target.hp!=hp or h.mp!=mp-s._school_rows[id].cost or not ui.stage.source_state.get("traps",{}).has(tile):return failed_at("click real commit",{"trap":s.traps,"target_hp":target.hp,"hp0":hp,"mp":h.mp,"mp0":mp,"stage_traps":ui.stage.source_state.get("traps",{}),"hud_mode":hud.modes,"actor":s.actor})
	var entered=false
	for n in 25:
		if s.actor==target.id:entered=true;break
		if not await wait_act():return false
		var next=s.act("defend",s.actor)
		if not next.ok:return false
		ui.handle_turn(next)
	if not entered or not await wait_act():return failed_at("enemy turn",{"actor":s.actor,"round":s.round_no})
	var actual=s.act("attack","hero2")
	if not actual.ok:return failed_at("enemy real action",actual)
	ui.handle_turn(actual)
	if not actual.events.any(func(z):return z.kind=="trap_trigger" and z.target==target.id and z.cell==tile) or s.traps.has(tile):return failed_at("trigger",{"actual":actual,"traps":s.traps})
	var event={"tile":tile,"path":route,"click_pixel":[ev.position.x,ev.position.y],"effects":actual.events}
	if id==TL.ICE:
		var frozen=actual.events.any(func(z):return z.kind=="freeze" and z.target==target.id)
		if not frozen:
			# Genuine 90% initial chance can fail. End the unchanged test
			# arena and try another legitimate new battle, not RNG edits.
			await return_noaward(before);return failed_at("naturally resisted",actual)
		if actual.events.any(func(z):return z.kind=="cast" and z.actor==target.id) or not target.has(Traps.FROZEN):return failed_at("freeze result",{"actual":actual,"target":target})
		var thaw=false
		for n in 25:
			if s.actor==target.id:break
			if not await wait_act():return false
			var r=s.act("defend",s.actor)
			if not r.ok:return false
			if r.events.any(func(z):return z.kind=="trap_thaw" and z.actor==target.id):thaw=true
			ui.handle_turn(r)
		if not thaw or target.has(Traps.FROZEN) or not "defend" in s.actions().map(func(a):return a.id):return failed_at("thaw",{"actor":s.actor,"target":target,"thaw":thaw})
	else:
		var amount=mini(5000,roundi(target.max_hp*.16))
		if hp-target.hp!=amount or not target.has(Traps.BURN) or int(target[Traps.BURN].turns)!=3:return failed_at("burn start",{"actual":actual,"target":target,"amount":amount,"hp0":hp})
		var ticks=[]
		for n in 65:
			if ticks.size()==3:break
			if not await wait_act():return false
			var r=s.act("defend",s.actor)
			if not r.ok:return false
			for z in r.events:
				if z.kind=="damage" and z.skill==id and z.target==target.id and z.get("phase")=="tick":ticks.append(z)
			ui.handle_turn(r)
		if ticks.size()!=3 or not ticks.all(func(z):return z.amount==amount) or hp-target.hp!=4*amount or target.has(Traps.BURN):return failed_at("burn ticks",{"ticks":ticks,"target":target,"amount":amount,"hp0":hp})
		event.ticks=ticks
	evidence[id]=event
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var resume="--resume-earned" in OS.get_cmdline_user_args()
	if not ck(h.get_file().begins_with("kx-traps-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"actual isolated saved/empty slot contract"):done();return
	if resume:
		if not ck(await start_host() and ui.profile.created_role.school_id==5 and ui.profile.level==193 and int(ui.profile.wins)==4 and ui.profile.martial_lessons.known.has("501001") and click("本门修习"),"actual earned cold existing test slot"):done();return
		var pg0=support_page()
		if not ck(pg0!=null and TL.IDS.all(func(id):return pg0.tabs.has(id) and pg0.tabs[id].icon!=null),"real source skill icons retained"):done();return
		await learn_and_play(pg0);return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real host data"):done();return
	var frm=form(ui.body);frm.school_buttons[5].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="实阵设伏";frm.name_input.text_changed.emit("实阵设伏")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual created formal Moon"):done();return
	for i in 4:
		if not ck(await earn(),"ordinary real reward "+str(i+1)):done();return
	if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"earned exact source level and silver"):done();return
	var pg=support_page()
	if not ck(pg!=null and TL.IDS.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null) and study_label(pg,"501001",str(pg.model.rows["501001"].name)),"original skill icons and legitimate prerequisite"):done();return
	await learn_and_play(pg)
func learn_and_play(pg):
	for id in TL.IDS:
		var learned=int(disk().profile.martial_lessons.known.get(id,0))
		for rank in range(learned+1,10):
			if not ck(grade_trap(pg,id,rank),"actual wallet source course "+id+"/"+str(rank)):done();return
	if not ck(click("返回探索") and await reload_host(),"actual cold learned both ninth ranks"):done();return
	var ok=false
	for attempt in 3:
		if await try_trap(TL.ICE):ok=true;break
	if not ck(ok,"real original actor walked on actual pixel selected ice cell, one lost opportunity only"):done();return
	if not ck(await try_trap(TL.FIRE),"actual ground path initial damage and three later actual individual turns"):done();return
	evidence.level=disk().profile.level;evidence.wins=disk().profile.wins;evidence.gold=disk().profile.gold;evidence.isolated={"level_xp":1,"reward_gold":2000};done()
