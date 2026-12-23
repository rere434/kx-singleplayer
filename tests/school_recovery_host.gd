extends "res://tests/school_support_host.gd"
const R=preload("res://game/school_recovery.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_RECOVERY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func find_picker(n):
	if n.has_signal("start_requested") and n.get("count_choice")!=null:return n
	for c in n.get_children():
		var hit=find_picker(c)
		if hit!=null:return hit
	return null
func enter_three_native()->bool:
	if not click("自选演武 · 无奖励"):return false
	var f=find_picker(ui.body);if f==null:return false
	var index=f.count_choice.get_item_index(3)
	if index<0:return false
	f.count_choice.select(index);f.count_choice.item_selected.emit(index)
	var ids=["401800","412600","211300"]
	for i in 3:
		var card=f.cards[i].select;var found=false
		for j in card.item_count:
			if card.get_item_metadata(j)==ids[i]:card.select(j);card.item_selected.emit(j);found=true;break
		if not found:return false
	return not f.launch.disabled and click("开始演武") and ui.screen=="battle" and ui.sim.battle_id==""
func wait_act()->bool:
	var timeout_=Time.get_ticks_msec()+6000
	while ui.screen=="battle" and ui.sim.result=="" and Time.get_ticks_msec()<timeout_:
		ui.auto_t.stop()
		if not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func drive_to(who:String)->bool:
	var limit=Time.get_ticks_msec()+120000
	while ui.sim.result=="" and Time.get_ticks_msec()<limit:
		if not await wait_act():return false
		var s=ui.sim
		if s.actor==who:return true
		var event=s.act("defend",s.actor)
		if not event.ok:return false
		ui.handle_turn(event)
	return false
func defeat_friendly(who:String)->bool:
	# Controlled legal adversary inputs in real no-award encounter, not
	# assigning/zeroing target HP or cloning a dummy corpse.
	var limit=Time.get_ticks_msec()+180000
	while ui.sim.result=="" and ui.sim.units[who].hp>0 and Time.get_ticks_msec()<limit:
		if not await wait_act():return false
		var s=ui.sim
		var event=s.act("attack",who) if s.actor.begins_with("enemy") else s.act("defend",s.actor)
		if not event.ok:return false
		ui.handle_turn(event)
	return ui.sim.units[who].hp==0
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-recovery-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh profile"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original startup"):done();return
	var frm=form(ui.body);frm.school_buttons[2].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="玉清召魂";frm.name_input.text_changed.emit("玉清召魂")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"true adventure start"):done();return
	for i in 3:
		if not ck(await earn(),"real earned normal victory "+str(i+1)):done();return
	if not ck(ui.profile.level>=128 and ui.profile.gold==6000 and click("本门修习"),"isolated earned actual source level and fee"):done();return
	var pg=support_page()
	if not ck(pg!=null and R.RECOVERY_IDS.all(func(id):return pg.tabs[id].icon!=null),"actual three new original skill icons"):done();return
	if not ck(click("召魂术") and pg.btn.disabled and not pg.skill_node.visible and pg.board_note.text.contains("原槽未标定"),"true prelesson gate, original unlocated slot"):done();return
	for pair in [["200022","治疗系"],["200020","灵血心诀"],["200032","召魂术"],["200024","玉清心诀"],["200005","辅助系"],["200007","天风护体"],["200012","祛邪术"]]:
		if not ck(study_label(pg,pair[0],pair[1]),"real course transaction "+pair[0]):done();return
	ck(pg.skill_node.visible and pg.board.texture!=null,"祛邪真实原树槽位")
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host(),"true old-slot cold startup"):done();return
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)),"three actual distinct original monsters, no reward"):done();return
	var s=ui.sim;var u=s.units.hero1;var v=s.units.hero2
	if not ck("6101360" in s.units.enemy1.skills and await drive_to("enemy1"),"genuine original chieftain skill available"):done();return
	var hit=s.act("6101360","hero2");ui.handle_turn(hit)
	if not ck(hit.ok and v.hp>0 and v.bleed>0 and await drive_to("hero1") and v.bleed>0,"real enemy source hits and applies original living bleed"):done();return
	var mp=u.mp;var prior=v.bleed
	if not ck(action("祛邪术　·　141 法力","200012","hero2") and u.mp==mp-141 and v.bleed==0,"actual legal selected cleanse removes real enemy bleed"):done();return
	evidence={"cleanse_real_bleed":[prior,v.bleed]}
	if not ck(await defeat_friendly("hero2") and s.result=="" and await drive_to("hero1"),"real controlled native opponent attacks kill companion, no direct HP modification"):done();return
	var name_=v.name;var avatar=v.source_appearance;var mp_other=v.mp;mp=u.mp;var expected=maxi(1,roundi(v.max_hp*.05))
	if not ck(s.targets("200032")==["hero2"] and action("召魂术　·　34 法力","200032","hero2") and v.hp==expected and v.mp==mp_other and u.mp==mp-34 and v.name==name_ and v.source_appearance==avatar,"actual skill-menu target and same body revive no extra mana"):done();return
	# The mechanism host emits existing target-picked UI signal; actual
	# dead model click/anim recovery is verified jointly by the FX seat.
	evidence.revive={"hp":v.hp,"max_hp":v.max_hp,"source_body":avatar,"mp_unchanged":mp_other}
	if not ck(await drive_to("hero1"),"real next owner turn"):done();return
	var start_hp=int(v.hp);var healed=mini(v.max_hp-v.hp,mini(1500,roundi(v.max_hp*.18)));mp=u.mp
	if not ck(action("玉清心诀　·　62 法力","200024","hero2") and u.mp==mp-62,"actual hot command"):done();return
	var tick_count=0;var prev=int(v.hp)
	if prev>start_hp:tick_count=1
	for i in 24:
		if Support.state(v,"200024").is_empty():break
		if not await wait_act():break
		var ev=s.act("defend",s.actor);if not ev.ok:break
		ui.handle_turn(ev)
		if v.hp>prev:tick_count+=1;prev=int(v.hp)
	var wanted=mini(v.max_hp-start_hp,2*mini(1500,roundi(v.max_hp*.18)))
	if not ck(tick_count==2 and int(v.hp)-start_hp==wanted and Support.state(v,"200024").is_empty(),"two true individual turn ticks restore expected real HP, then expire"):done();return
	evidence.hot={"start":start_hp,"end":v.hp,"ticks":tick_count,"per_cap":healed,"actual_gain":v.hp-start_hp}
	await create_timer(2.4).timeout;ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"no-award battle death/recovery never mutates formal save")
	evidence.actual_level=save.level;evidence.actual_wins=save.wins;evidence.actual_gold=save.gold;evidence.test_rules={"level_xp":1,"reward_gold":2000}
	done()
