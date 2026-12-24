extends "res://tests/full_gear_addition_host.gd"
const SocketService=preload("res://game/socket_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("GEM_FUSION_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func open_fusion():
	if not click("宝石工匠 · 融合"):return null
	return ui.body.find_child("GemFusion",true,false)
func strip_robe_gem(id:String)->Dictionary:
	var p=ui.profile.duplicate(true);p[State.KEY].pieces[id].socket.gem=""
	return model(p).units.hero1
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-gem-fusion-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"own prior isolated M40 natural test copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var weapon="431013";var robe="133001";var lo=State.MANA_GEM;var mid="8001020";var hi="8001021";var prior=disk().profile
	if not ck(int(prior.wins)==13 and int(prior.gold)==22 and State.record(prior,weapon).uid==1 and State.record(prior,weapon).rank==2 and State.record(prior,robe).uid==2 and State.record(prior,robe).rank==1,"exact M40 earned 13 wins, no granted resources"):finish();return
	if not ck(await start_host(),"actual world from earned prior state"):finish();return
	for i in 4:
		if not ck(await duel(),"legitimate ordinary victory "+str(14+i)):finish();return
	if not ck(int(ui.profile.gold)==310 and int(ui.profile.wins)==17 and open_bag(),"four real victories fund original ten stone input at default prices"):finish();return
	var p=open_fusion()
	if not ck(p!=null and p.art.diagnostics.OriginalFusionDialog.loaded and p.art.diagnostics.OriginalFusionChoice.loaded and p.family_buttons.size()==7 and not p.family_buttons["8001001"].disabled and not p.family_buttons["8001010"].disabled and p.actual_npc().contains("鲁广智"),"original dialog background/choice seven kinds, actual NPC source, experience supported, power applies only to wearer score"):finish();return
	p.family_buttons[lo].pressed.emit();p.tier_buttons[0].pressed.emit()
	if not ck(p.fuse_button.disabled and not p.buy_button.disabled and p.economy.text.contains("240银") and p.stock.text.contains("0 / 10"),"original ten requirement and explicit cheaper local mid direct retail"):finish();return
	var mark=State.record(ui.profile,weapon).duplicate(true);var armor_mark=State.record(ui.profile,robe).duplicate(true)
	var file_before=FileAccess.get_file_as_bytes(SLOT);p.buy_button.pressed.emit()
	if not ck(p.confirm.visible and p.detail.text.contains("240银") and file_before==FileAccess.get_file_as_bytes(SLOT),"bulk convenience requires separate approved local purchase"):finish();return
	p.cancel.pressed.emit()
	ck(file_before==FileAccess.get_file_as_bytes(SLOT),"cancel no payment")
	p.buy_button.pressed.emit();p.confirm.pressed.emit()
	if not ck(p.status.text.begins_with("已保存") and disk().profile.gold==70 and disk().profile.inventory.get(lo)==10 and not disk().profile.inventory.has(mid) and p.buy_button.disabled and not p.fuse_button.disabled,"actual default 240 earned silver purchases ten matching stones separately"):finish();return
	file_before=FileAccess.get_file_as_bytes(SLOT);p.fuse_button.pressed.emit();var saved=p.persist_profile;p.persist_profile=func(_x):return {"ok":false}
	p.confirm.pressed.emit();p.persist_profile=saved
	ck(file_before==FileAccess.get_file_as_bytes(SLOT) and disk().profile.inventory.get(lo)==10,"failed original fusion write keeps ten actual stones")
	p.fuse_button.pressed.emit();p.confirm.pressed.emit()
	if not ck(p.status.text.begins_with("已保存") and int(ui.profile.gold)==70 and not disk().profile.inventory.has(lo) and disk().profile.inventory.get(mid)==1 and same_marker(State.record(disk().profile,weapon),mark) and same_marker(State.record(disk().profile,robe),armor_mark),"actual ten input->one original mid, no fee default, no physical item changes"):finish();return
	if not ck(click("返回人物背包"),"back to actual bag with fused item"):finish();return
	var pg=open_socket()
	if not ck(pg!=null and choose(pg,robe) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and select_bag_if_ready(),"earned real first robe hole (50 silver)"):finish();return
	if not ck(set_gem(pg,mid) and perform(pg,pg.inlay_button) and State.record(ui.profile,robe).uid==2 and State.record(ui.profile,robe).rank==1 and State.record(ui.profile,robe).socket.gem==mid and not ui.profile.inventory.has(mid),"fused actual mid gem in same +1 quality robe"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"actual fight with fused mid gem"):finish();return
	var actual=ui.sim.units.hero1.duplicate(true);var base=strip_robe_gem(robe)
	if not ck(actual.max_mp==base.max_mp+400 and actual.socket_weapon_damage==250 and ui.sim.units.hero2.max_mp==model(ui.profile).units.hero2.max_mp and await auto_win() and click("返回地图") and open_bag() and int(ui.profile.wins)==18 and int(ui.profile.gold)==92,"actual medium +400MP alongside prior physical weapon, eighteenth win"):finish();return
	# Only test-local purchase-price knob is lowered for the 30-input high-tier edge. No injected gold/stone.
	var cfg=FileAccess.open(SocketService.LOCAL,FileAccess.WRITE);cfg.store_string('{"mid_silver":2}');cfg.close()
	p=open_fusion();p.family_buttons[lo].pressed.emit();p.tier_buttons[1].pressed.emit()
	if not ck(p.stock.text.contains("0 / 30") and not p.buy_button.disabled and p.fuse_button.disabled and p.economy.text.contains("60银"),"test-local configured acquisition price only, native thirty input unchanged"):finish();return
	p.buy_button.pressed.emit();p.confirm.pressed.emit()
	if not ck(disk().profile.inventory.get(mid)==30 and int(ui.profile.gold)==32 and State.record(ui.profile,robe).socket.gem==mid,"actual 30 spare mid materials, installed mid excluded"):finish();return
	p.fuse_button.pressed.emit();p.confirm.pressed.emit()
	if not ck(not disk().profile.inventory.has(mid) and disk().profile.inventory.get(hi)==1 and State.record(ui.profile,robe).socket.gem==mid and int(ui.profile.gold)==32,"actual exact 30 loose mid->high, original equipped mid not consumed by craft"):finish();return
	if not ck(click("返回人物背包"),"return from actual high conversion"):finish();return
	pg=open_socket()
	if not ck(choose(pg,robe) and set_gem(pg,hi) and perform(pg,pg.replace_button) and State.record(ui.profile,robe).socket.gem==hi and State.record(ui.profile,robe).uid==2 and State.record(ui.profile,robe).rank==1 and not ui.profile.inventory.has(mid) and not ui.profile.inventory.has(hi) and int(ui.profile.gold)==20,"actual replace consumes fused high, destroys old installed mid, same physical robe"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SocketService.LOCAL))
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"remove only test-local price override and cold reload real game"):finish();return
	var final=ui.sim.units.hero1;var naked=strip_robe_gem(robe)
	ck(final.max_mp==naked.max_mp+500 and final.socket_weapon_damage==250 and State.record(ui.profile,weapon).rank==2 and State.record(ui.profile,robe).uid==2 and int(State.record(ui.profile,robe).rank)==1,"actual high fused native +500 MP survives cold, other equipment state preserved")
	measures={"continued_from_wins":13,"wins":ui.profile.wins,"first_input":10,"second_input":30,"default_first_cost":240,"test_mid_unit_silver":2,"mid_mp":400,"high_mp":500,"mid_actual":actual.max_mp,"high_actual":final.max_mp,"gold":ui.profile.gold,"uid":2,"weapon_damage":250}
	finish()
# Test only verifies the UI resolves the real chosen armor after opening.
func select_bag_if_ready()->bool:return State.record(ui.profile,"133001").socket.holes==1
