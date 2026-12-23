extends "res://tests/school_native_sword_host.gd"
const Pace=preload("res://fx/turn_presentation_policy.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BATTLE_PRESENTATION_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func wait_open()->bool:
	var deadline=Time.get_ticks_msec()+25000
	while ui.screen=="battle" and Time.get_ticks_msec()<deadline:
		ui.auto_t.stop()
		if not ui.battle_presentation_blocked() and not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func current_core(s)->Dictionary:
	var out={}
	for id in s.units:out[id]={"hp":s.units[id].hp,"mp":s.units[id].mp,"sd":s.units[id].side,"appearance":s.units[id].source_appearance,"formation":s.units[id].get("formation",0)}
	return {"units":out,"actor":s.actor,"round":s.round_no,"pos":s.pos,"order":s.order.duplicate(),"rng":str(s.rng.state),"result":s.result}
func guard_attempts()->bool:
	var s=ui.sim;var st=ui.stage;var before=current_core(s);var state=st.last_presentation.duplicate(true);var remain=st.presentation_remaining()
	ui.pick_battle_command("defend");ui.take_turn();ui.on_arena_target("enemy2");ui.swap_yuanying()
	ui.toggle_auto();ui.advance_auto();ui.toggle_auto();ui.auto_t.stop()
	return current_core(s)==before and st.last_presentation==state and st.presentation_remaining()>=remain-.001 and ui.battle_presentation_blocked()
func menu_pointer(id:String)->bool:
	var stage=ui.stage;var sk=ui.sim._skill(id);var hud=stage.get_node("BattleHUD")
	if not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id:return false
	# All actual arena target input passes through the same main gate.
	var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=stage._chest("hero1" if id=="100001" else "enemy2")
	stage._gui_input(mouse);ui.auto_t.stop();return true
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-battle-presentation-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"copy of only actual earlier earned grade-I isolated formal slot"):done();return
	var saved=disk().profile;var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(int(saved.level)==193 and int(saved.wins)==4 and int(saved.martial_lessons.known.get("100003",0))==1 and int(saved.martial_lessons.known.get("100001",0))==1,"actual previously purchased original source grade I"):done();return
	OS.unset_environment(Pace.ENV)
	if not ck(Pace.settings(false).mode=="native" and await start_host(),"cold actual source original-presentation default"):done();return
	var before_native={}
	for mode in ["native","fast"]:
		if mode=="fast":OS.set_environment(Pace.ENV,"fast")
		ui.home();raw=FileAccess.get_file_as_bytes(SLOT)
		if not ck(enter_three_native(),"actual same three original opponents "+mode):done();return
		await process_frame;await process_frame
		ui.auto_t.stop();var s=ui.sim;var stage=ui.stage
		# Reproducible isolated, no-award comparison only. Same actual encounter,
		# legal learned profile, seed and commands, no modifying HP, MP or known.
		s.rng.seed=914372
		if not ck(await drive_to("hero1"),"actual same owner turn "+mode):done();return
		# Modal uses same name/visible contract as system settings; verify
		# blocking itself without depending on the separately developed dialog.
		var dialog=AcceptDialog.new();dialog.name="PlayerSettingsDialog";ui.add_child(dialog);dialog.popup_centered()
		var frozen=current_core(s);ui.pick_battle_command("defend");ui.take_turn();ui.toggle_auto();ui.advance_auto()
		if not ck(ui.battle_presentation_blocked() and current_core(s)==frozen and ui.auto_t.is_stopped(),"visible Settings modal refuses manual/auto commit "+mode):done();return
		dialog.hide();ui.remove_child(dialog);dialog.queue_free();ui.refresh_battle();ui.auto_t.stop()
		if not ck(not ui.battle_presentation_blocked() and menu_pointer("100001") and int(s.units.hero1.formation)>0 and stage.presentation_blocked(),"actual original formation command and common visual gate "+mode):done();return
		if not ck(guard_attempts(),"manual/auto repeated attempts, toggle cannot shorten active source gate "+mode):done();return
		if not ck(await wait_open() and await drive_to("hero1"),"legitimate later owner turn after shared gate opens "+mode):done();return
		var v=s.units.enemy2;var hp=int(v.hp);var mp=int(s.units.hero1.mp);var fx=stage.sk_fx;var before_fx=fx.issued_fx;var hits={"n":0};var pops=0
		fx.action_cue.connect(func(id,phase,_code):
			if id=="100003" and phase=="hit":hits.n+=1)
		var before_cast=current_core(s)
		if not ck(menu_pointer("100003"),"true learned source sword via actual scene target "+mode):done();return
		var after_cast=current_core(s)
		var rec=stage.last_presentation.duplicate(true);var loss=hp-int(v.hp)
		if not ck(loss>0 and int(s.units.hero1.mp)==mp-48 and rec.ok and rec.mode==mode and rec.usable_media and fx.issued_fx==before_fx+1 and stage.actors.hero1.action=="source:618","actual single HP/MP result and real original own start art "+mode):done();return
		var beats=fx._queue.filter(func(q):return str(q.id)=="100003" and q.ph=="hit").map(func(q):return snappedf(float(q.time),.001))
		var expected=3 if int(v.hp)>0 else 1
		if not ck(beats.size()==expected and (is_equal_approx(float(rec.scale),1.) if mode=="native" else is_equal_approx(float(rec.hold),.42) and float(rec.scale)<.2),"same native source timeline or explicit compressed time only "+mode):done();return
		if not ck(guard_attempts(),"actual sword pending; public manual/auto commands do not consume another turn "+mode):done();return
		var started=Time.get_ticks_msec();var until=started+25000
		while stage.presentation_blocked() and Time.get_ticks_msec()<until:
			ui.auto_t.stop()
			pops=maxi(pops,stage.tips.filter(func(q):return q.id==v.id and q.text=="−%d"%loss).size())
			await process_frame
		pops=maxi(pops,stage.tips.filter(func(q):return q.id==v.id and q.text=="−%d"%loss).size())
		if not ck(not stage.presentation_blocked() and not stage.get_node("BattleHUD").cast_lock and pops==1 and hits.n==expected and current_core(s)==after_cast,"same authoritative state, source cues once, true shared gate unlocked "+mode):done();return
		var comparison={"before":before_cast,"after":after_cast,"loss":loss,"mana":mp-int(s.units.hero1.mp)}
		if mode=="native":before_native=comparison
		else:
			if not ck(comparison==before_native,"same actual three-body battle seed, orders, HP/MP, targets and one result under both paces"):done();return
			ck(Pace.settings(false).mode=="native","fast explicit runtime override does not overwrite saved native choice")
		evidence[mode]={"actual_loss":loss,"actual_mp":comparison.mana,"actor_after":s.actor,"round_after":s.round_no,"source_cues":hits.n,"actual_popup_max":pops,"original_source_clip":"c3/0001/420/618.c3","presentation":rec,"native_or_scaled_beats":beats,"observed_wait_ms":Time.get_ticks_msec()-started}
		# The first *valid* post-gate automatic submission really advances.
		ui.toggle_auto();var old=current_core(s);ui.advance_auto();ui.auto_t.stop()
		if not ck(current_core(s)!=old and ui.battle_presentation_blocked(),"true next automatic action only after opening "+mode):done();return
		var retired=weakref(stage)
		if not ck(click("返回资源台"),"explicit exit cancels current in-progress presentation "+mode):done();return
		await process_frame;await process_frame
		print("PRESENT_RETIRE ",JSON.stringify({"mode":mode,"freed":retired.get_ref()==null,"same_slot":FileAccess.get_file_as_bytes(SLOT)==raw}))
		if not ck(retired.get_ref()==null and FileAccess.get_file_as_bytes(SLOT)==raw,"old scene freed, no reward or formal save changes "+mode):done();return
	OS.unset_environment(Pace.ENV)
	done()
