extends "res://tests/created_school_route.gd"
# Actual new player, tuition, ordinary victories and cold reload, no direct writes to gold, XP, HP, or spell levels.
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PENGLAI_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"observed":proof,"scope":"Godot 4.6 Linux headless user controls/timer; not a Windows or pixel test"}));quit(0 if failures.is_empty() else 1)
func fight_win()->bool:
	if not ck(click("进入斗法") and ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty(),"ordinary source-backed map fight"):return false
	var old=int(ui.profile.wins);if not ck(click("自动 / 手动") and ui.automated,"user switches to auto"):return false
	var steps=0
	while ui.sim.result=="" and steps<700:
		ui.auto_t.timeout.emit();steps+=1;await process_frame
	return ck(ui.sim.result=="win" and ui.profile.wins==old+1 and disk().profile.wins==old+1 and click("返回地图"),"real ordinary win saved once and returned")
func close_course()->bool:return click("返回背包") and click("返回探索") and ui.screen=="world"
func rank2skills()->bool:
	return ui.profile.get(M.KEY,{}).get("known",{}).get("200022")==2 and ui.profile[M.KEY].known.get("200005")==2
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-penglai-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not D.slot_artifacts(SLOT),"isolated empty player slot"):done();return
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽") and click("蓬莱") and click("男修 · 0003"),"create actual Penglai identity"):done();return
	var form=scan_view(ui.body,"creation_page");form.name_input.text=HERO;form.name_input.text_changed.emit(HERO);form.nickname.text=PET;form.nickname.text_changed.emit(PET)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存"),"new native pet saved"):done();return
	await process_frame;await process_frame
	if not ck(ui.screen=="world" and ui.profile.gold==0 and is_named(ui.profile) and ui.profile.level==13,"starts poor at actual chosen identity and level13"):done();return
	if not await fight_win():done();return
	if not ck(lessons() and click("治疗系") and preload("res://tests/school_ui_actions.gd").pay(ui) and preload("res://tests/school_ui_actions.gd").inspect(ui) and ui.profile.gold==60,"new hero first victory invests in tier1; next quote inspection does not debit"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and ui.profile.gold==36 and disk().profile[M.KEY].known["200022"]==2,"first real heal rank2 purchase costs 24"):done();return
	if not ck(click("辅助系") and preload("res://tests/school_ui_actions.gd").pay(ui) and ui.profile.gold==16 and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and close_course(),"auxiliary rank2 correctly blocked at 13 after first real purchase"):done();return
	var loops=0
	while ui.profile.level<15 and loops<8:
		if not await fight_win():done();return
		loops+=1
	if not ck(ui.profile.level>=15 and loops>0 and lessons() and click("辅助系") and preload("res://tests/school_ui_actions.gd").pay(ui) and rank2skills(),"ordinary battles actually reach 15; second skill upgraded"):done();return
	if has_method("after_second_grade"):
		await call("after_second_grade");return
	var before=FileAccess.get_file_as_bytes(SLOT);var w=int(ui.profile.wins);var money=int(ui.profile.gold)
	if not ck(await fresh_home() and before==FileAccess.get_file_as_bytes(SLOT) and rank2skills() and is_named(ui.profile) and ui.profile.gold==money and await world_from_home(),"cold boot keeps person, both rank2 records and purse; no slot rewrite"):done();return
	if not ck(click("进入斗法") and ui.sim._skill("200022").rank==2 and ui.sim._skill("200005").rank==2,"real ordinary battle book snapshots both restored tiers"):done();return
	var buff=false;var heal=false;var turns=0
	while ui.sim.result=="" and turns<650:
		turns+=1
		if str(ui.sim.actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		var actor=str(ui.sim.actor)
		if actor=="hero1" and not buff:
			if not await active():continue
			var mp=ui.sim.units.hero1.mp
			if not ck(click("法术") and click("神兵护法　·　10 法力"),"source rank2 buff selectable with 10MP label"):done();return
			ui.stage.target_picked.emit("hero2")
			buff=(ui.sim.units.hero1.mp==mp-10 and int(ui.sim.units.hero2.get("penglai_guardians_pct",0))==11 and ui.sim.units.hero2.penglai_guardians==2)
			if not ck(buff,"actual board click applies +11 percent for two turns"):done();return
		elif actor=="hero1" and not heal:
			if not await active():continue
			var target="";var max_gap=0
			for uid in ["hero1","hero2","pet1","pet2"]:
				if not ui.sim.units.has(uid):continue
				var unit=ui.sim.units[uid];var gap=int(unit.max_hp-unit.hp)
				if gap>max_gap and unit.hp>0:target=uid;max_gap=gap
			if target!="":
				var t=ui.sim.units[target];var hp=int(t.hp);var mx=int(t.max_hp);var mp=int(ui.sim.units.hero1.mp)
				if not ck(click("法术") and click("先天愈伤术　·　14 法力"),"live heal rank2 selectable"):done();return
				ui.stage.target_picked.emit(target)
				heal=(t.hp==mini(mx,hp+roundi(mx*.15)) and t.hp>hp and ui.sim.units.hero1.mp==mp-14)
				proof.heal={"target":target,"before":hp,"after":t.hp,"max":mx}
				if not ck(heal,"real enemy injury healed at 15% with 14MP"):done();return
			else:ui.pick_battle_command("defend")
		else:
			# The exact host command normally emitted by Defense; advance till loss without waiting out every animation.
			ui.pick_battle_command("defend")
		await process_frame
	if not ck(buff and heal and ui.sim.result=="lose" and disk().profile.wins==w and disk().profile.gold==money and rank2skills(),"subsequent ordinary defeat awards nothing and does not remove lessons"):done();return
	proof.wins=w;proof.final_gold=money;proof.required_level=ui.profile.level;proof.defeat_turns=turns
	# Return through the real host before quitting; wait only for observed arena-owned native audio.
	var sound=ui.stage.sk_fx.audio;sound.watch_retirement()
	var refs=sound.retirement_probes();refs.append_array(sound._streams.values().map(func(s):return weakref(s)))
	proof.audio_probes=refs.size()
	if not ck(not refs.is_empty() and click("返回地图") and ui.screen=="world" and sound.closed,"defeated player returns to map; actual native audio stopped"):done();return
	var started=Time.get_ticks_msec()
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-started<3000:await process_frame
	ck(not refs.any(func(w):return w.get_ref()!=null),"arena native playback and its streams released after return")
	proof.retirement_ms=Time.get_ticks_msec()-started
	done()
