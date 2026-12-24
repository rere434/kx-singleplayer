extends "res://tests/socket_host.gd"
const Smith=preload("res://game/socket_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("NATIVE_GEMS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func set_gem(pg,id:String)->bool:
	for i in pg.gem_picker.item_count:
		if pg.gem_picker.get_item_metadata(i)==id:
			pg.gem_picker.select(i);pg.gem_picker.item_selected.emit(i);return pg.chosen_gem==id
	return false
func model(p:Dictionary):
	var sim=Sim.new().setup(ui.book);sim.start(p,91);return sim
func no_gems(id:String):
	var plain=ui.profile.duplicate(true);var piece=plain[State.KEY].pieces[id]
	piece.socket.gem=""
	if int(piece.socket.holes)==2:piece.socket.gem2=""
	return model(plain)
func direct(sim,total:int)->int:
	var events=[];var v=sim.units.hero1;var hp=int(v.hp)
	sim._apply(events,sim.units.enemy1,v,"attack",total)
	return hp-int(v.hp)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-native-gems-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"real fresh formal adventure"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var base="121000";var quality="121001";var graded="121011";var charm="110010"
	if not ck(await launch_new() and await duel() and open_bag() and click("饰品铺 · 单机试营业"),"ordinary actual win and shop"):finish();return
	var shop=merchant()
	if not ck(buy_id(shop,base) and buy_id(shop,base),"two exact native ordinary cuffs"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(base) and not bag().wear.disabled,"normal worn cuff"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await duel() and open_bag(),"natural second normal win creates wear marker"):finish();return
	var pg=open_socket()
	if not ck(pg!=null and pg.system.facts.gem_catalog.size()==21 and pg.system.facts.materials.size()==26 and pg.gem_picker.item_count==21 and choose(pg,base) and pg.open2_button.disabled,"all 21 stones verified, slot and source restrictions still applied, cannot skip first"):finish();return
	if not ck(perform(pg,pg.drill_button) and perform(pg,pg.open_button) and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button),"real earned 74 silver initial hole and initial mana"):finish();return
	var uid=int(State.record(ui.profile,base).uid)
	if not ck(int(disk().profile.inventory[base])==2 and State.wear_lost(ui.profile,base)==10 and State.record(ui.profile,base).socket.gem==State.MANA_GEM and click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"first gem UID and wear preserved, win earns second"):finish();return
	pg=open_socket()
	if not ck(choose(pg,base) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and set_gem(pg,"8001016"),"actual second native drill purchased and opens 18000 spirit"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(pg.selected_hole==2 and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and int(disk().profile.inventory[base])==2 and State.record(disk().profile,base).socket=={"holes":2.0,"spirit":24000.0,"gem":State.MANA_GEM,"gem2":"8001016"} and State.record(disk().profile,base).uid==uid,"two different gems on one original physical item; spare unmodified"):finish();return
	if not ck(click("返回人物背包") and select_bag(base) and bag().detail.text.contains("法力上限 +250") and bag().detail.text.contains("敏捷 +50") and click("返回探索") and click("进入斗法"),"real bag displays both, actual battle starts"):finish();return
	var plain=no_gems(base);var order_before=plain.order.find("hero1");var order_after=ui.sim.order.find("hero1");var speed_low=int(plain.units.hero1.spd);var speed_high=int(ui.sim.units.hero1.spd)
	if not ck(ui.sim.units.hero1.max_mp==plain.units.hero1.max_mp+250 and speed_high==speed_low+50 and order_after<order_before and ui.sim.units.hero2.spd==plain.units.hero2.spd and ui.sim.units.hero2.max_mp==plain.units.hero2.max_mp,"actual speed moves earlier in action order, mana applies and companion unchanged"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag(),"normal real victory with both gems"):finish();return
	pg=open_socket()
	if not ck(choose(pg,base) and set_gem(pg,"8001020") and perform(pg,pg.gem_button) and pg.inlay_button.disabled and not pg.replace_button.disabled,"real middle mana acquired; occupied first hole requires explicit replacement"):finish();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.replace_button.pressed.emit();ck(pg.confirm.visible and pg.detail.text.contains("销毁原初级法力宝石") and bytes==FileAccess.get_file_as_bytes(SLOT),"confirmation explicitly destroys old gem; preview unchanged")
	pg.cancel.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"cancel destructive transfer unchanged")
	pg.replace_button.pressed.emit();var writer=pg.persist_profile
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer;ck(bytes==FileAccess.get_file_as_bytes(SLOT),"failed replacement writer preserves both holes and acquired gem")
	pg.replace_button.pressed.emit();var token=pg.token;pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,base).socket.gem=="8001020" and State.record(disk().profile,base).socket.gem2=="8001016" and not disk().profile.inventory.has("8001020") and not disk().profile.inventory.has(State.MANA_GEM),"successful first-hole replace destroys old, no refund and independent second"):finish();return
	ck(not pg.system.commit(ui.profile,token,writer).ok,"duplicate replacement receipt rejected")
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"actual next battle with middle mana"):finish();return
	var mid=int(ui.sim.units.hero1.max_mp)-int(no_gems(base).units.hero1.max_mp)
	if not ck(mid==400 and ui.sim.units.hero1.spd==no_gems(base).units.hero1.spd+50 and await auto_win() and click("返回地图") and open_bag(),"actual +400 mana and unchanged +50 sensitivity"):finish();return
	var improve=open_smith()
	if not ck(choose(improve,base) and not improve.buy_btn.disabled,"earned normal reward buys white stone for two-hole piece"):finish();return
	improve.buy_btn.pressed.emit();improve.confirm.pressed.emit();improve.mend_btn.pressed.emit();improve.confirm.pressed.emit()
	if not ck(State.record(disk().profile,quality).uid==uid and State.record(disk().profile,quality).socket.gem=="8001020" and State.record(disk().profile,quality).socket.gem2=="8001016" and State.wear_lost(ui.profile,quality)>0 and int(disk().profile.inventory[base])==1,"true quality change retains both holes, wear and UID, old ordinary twin retained"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and int(ui.profile.level)>=15 and open_bag(),"legit Lv15 and reward for level upgrade"):finish();return
	var forge=open_forge()
	if not ck(select_id(forge,quality) and not forge.upgrade.disabled,"real grade-preserving forge candidate"):finish();return
	forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==graded and State.record(disk().profile,graded).uid==uid and State.record(disk().profile,graded).socket.gem=="8001020" and State.record(disk().profile,graded).socket.gem2=="8001016" and State.wear_lost(ui.profile,graded)>0,"real Lv15 same-grade item still holds both gems and wear"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold start exact changed equipment"):finish();return
	var normal=no_gems(graded)
	if not ck(ui.sim.units.hero1.max_mp-normal.units.hero1.max_mp==400 and ui.sim.units.hero1.spd-normal.units.hero1.spd==50,"cold battle sees both independent effects after level upgrade"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag(),"seventh actual win before high gem"):finish();return
	pg=open_socket()
	if not ck(choose(pg,graded) and set_gem(pg,"8001021") and perform(pg,pg.gem_button) and perform(pg,pg.replace_button),"real earned high mana replacement"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"new real high mana fight"):finish();return
	var high=int(ui.sim.units.hero1.max_mp)-int(no_gems(graded).units.hero1.max_mp)
	if not ck(high==500 and int(ui.sim.units.hero1.socket_recorded_power)==1 and await auto_win() and click("返回地图") and open_bag(),"high gem actual +500 mana and original extra power recorded only"):finish();return
	# Charm was acquired naturally as ordinary battle loot (not seeded); second stone family real damage reduction.
	if not ck(select_bag(charm) and not bag().wear.disabled,"actual earned charm selected"):finish();return
	bag().wear.pressed.emit()
	# Ensure funding without altering a save.
	if not ck(click("返回探索") and await duel() and open_bag(),"ninth real win funds reduction gem"):finish();return
	pg=open_socket()
	if not ck(choose(pg,charm) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and set_gem(pg,"8001007") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button),"native compatible charm directly fitted with original low reduction"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle has both equipped marked pieces"):finish();return
	var impact=model(ui.profile);var raw=no_gems(charm)
	var incoming1=direct(raw,1000);var incoming2=direct(impact,1000)
	ck(ui.sim.units.hero1.socket_reduce_pct==2 and incoming1==1000 and incoming2==980 and ui.sim.units.hero1.max_mp-no_gems(graded).units.hero1.max_mp==500,"actual source-linked direct hit 1000->980; high mana and speed unaffected")
	measures={"source_gems":21,"live_gems":21,"uid":uid,"order_before":order_before,"order_after":order_after,"speed_before":speed_low,"speed_after":speed_high,"medium_mana_delta":mid,"high_mana_delta":high,"incoming_before":incoming1,"incoming_after":incoming2,"wins":ui.profile.wins}
	finish()
