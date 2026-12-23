extends "res://tests/addition_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("SOCKET_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func open_socket():
	if not click("宝石镶嵌 · 首孔"):return null
	return ui.body.find_child("SocketSmith",true,false)
func perform(pg,b:Button)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-socket-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated real fresh character"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var base="121000";var qual="121001";var target="121011"
	if not ck(await launch_new() and await duel() and open_bag() and click("饰品铺 · 单机试营业"),"first actual victory"):finish();return
	var shop=merchant()
	if not ck(shop!=null and buy_id(shop,base) and buy_id(shop,base),"two naturally bought identical base cuffs"):finish();return
	shop.back.pressed.emit();if not ck(select_bag(base) and not bag().wear.disabled,"select real cuff"):finish();return
	bag().wear.pressed.emit()
	var add=open_add()
	if not ck(choose(add,base) and stone(add) and add_stone(add) and State.record(ui.profile,base).rank==1 and int(ui.profile.gold)==2,"actual +1 addition before socket"):finish();return
	var uid=int(State.record(ui.profile,base).uid)
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and int(ui.profile.gold)==74 and open_bag(),"second natural victory funds genuine materials"):finish();return
	var before=Sim.new().setup(ui.book);before.start(ui.profile,91);var old_mp=before.units.hero1.max_mp;var old_atk=before.units.hero1.atk
	var pg=open_socket()
	if not ck(pg!=null and pg.system.facts.items.size()==85 and pg.art.diagnostics.Pack_BG.loaded and choose(pg,base) and pg.inlay_button.disabled and pg.open_button.disabled and pg.inset.text.contains("零孔"),"actual zero-hole selected, no free opening or inserting"):finish();return
	if not ck(perform(pg,pg.drill_button) and perform(pg,pg.gem_button) and int(disk().profile.gold)==0 and disk().profile.inventory.get(State.DRILL)==1 and disk().profile.inventory.get(State.MANA_GEM)==1 and pg.inlay_button.disabled,"buy real source tool and gem with earned 50+24; still zero holes"):finish();return
	if not ck(perform(pg,pg.open_button) and pg.open_button.disabled and State.record(disk().profile,base).uid==uid and State.record(disk().profile,base).socket=={"holes":1.0,"spirit":6000.0,"gem":""} and State.record(disk().profile,base).rank==1 and not disk().profile.inventory.has(State.DRILL) and int(disk().profile.inventory[base])==2,"real first hole on same marked item, ordinary twin remains plain"):finish();return
	var empty=Sim.new().setup(ui.book);empty.start(ui.profile,91)
	ck(empty.units.hero1.max_mp==old_mp,"empty first hole is not a gem or mana buff")
	var old=FileAccess.get_file_as_bytes(SLOT);pg.inlay_button.pressed.emit();ck(pg.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"inlay preview no material spend")
	pg.cancel.pressed.emit();ck(old==FileAccess.get_file_as_bytes(SLOT),"cancel intact")
	pg.inlay_button.pressed.emit();var writer=pg.persist_profile
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer
	ck(old==FileAccess.get_file_as_bytes(SLOT) and disk().profile.inventory.get(State.MANA_GEM)==1,"failed inlay save retains exact gem and hole")
	pg.inlay_button.pressed.emit();var token=pg.token;pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,base).socket.gem==State.MANA_GEM and State.record(disk().profile,base).uid==uid and not disk().profile.inventory.has(State.MANA_GEM) and int(disk().profile.inventory[base])==2 and pg.inlay_button.disabled,"exact single gem consumed, no second insertion"):finish();return
	old=FileAccess.get_file_as_bytes(SLOT);ck(not pg.system.commit(ui.profile,token,writer).ok and old==FileAccess.get_file_as_bytes(SLOT),"duplicate receipt refused")
	if not ck(click("返回人物背包") and select_bag(base) and bag().detail.text.contains("法力上限 +250") and click("返回探索") and await reload_host() and click("进入斗法"),"actual marked item displayed with gem, cold start normal battle"):finish();return
	var new_mp=ui.sim.units.hero1.max_mp
	if not ck(new_mp==old_mp+250 and ui.sim.units.hero1.atk==old_atk and ui.sim.units.hero2.max_mp==before.units.hero2.max_mp,"only wearer mana +250, addition attack unchanged, companion unaffected"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag(),"genuine victory with gem"):finish();return
	var improve=open_smith()
	if not ck(choose(improve,base),"quality window choose marked piece"):finish();return
	improve.buy_btn.pressed.emit();improve.confirm.pressed.emit();improve.mend_btn.pressed.emit();improve.confirm.pressed.emit()
	if not ck(State.record(disk().profile,qual).uid==uid and State.record(disk().profile,qual).rank==1 and State.record(disk().profile,qual).socket.gem==State.MANA_GEM and State.record(disk().profile,base).is_empty() and int(disk().profile.inventory[base])==1 and Gear.worn(disk().profile,"wrist")==qual,"quality change preserves gem, rank, UID; old white twin ordinary"):finish();return
	if not ck(click("返回人物背包") and click("返回探索"),"return world"):finish();return
	for i in 2:
		if not ck(await duel(),"normal victory "+str(i+4)):finish();return
	if not ck(int(ui.profile.level)==15 and open_bag(),"natural Lv15"):finish();return
	add=open_add()
	if not ck(choose(add,qual) and stone(add) and add_stone(add) and stone(add) and add_stone(add) and State.record(disk().profile,qual).rank==2 and State.record(disk().profile,qual).socket.gem==State.MANA_GEM and State.record(disk().profile,qual).uid==uid,"actual +2 after socket preserves original gem and UID"):finish();return
	if not ck(click("返回人物背包"),"back to equipment"):finish();return
	var forge=open_forge()
	if not ck(select_id(forge,qual) and not forge.upgrade.disabled and forge.detail.text.contains("初级法力宝石"),"level forge identifies socket-bearing marked piece"):finish();return
	forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==target and State.record(disk().profile,target).rank==2 and State.record(disk().profile,target).socket.gem==State.MANA_GEM and State.record(disk().profile,target).uid==uid and Gear.worn(disk().profile,"wrist")==target and int(disk().profile.inventory[base])==1,"same UID+2 quality1 gem preserved through actual level change"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"real cold restart upgraded socketed item"):finish();return
	var mp_worn=ui.sim.units.hero1.max_mp
	if not ck(await auto_win() and click("返回地图") and open_bag() and select_bag(target) and not bag().clear_wear.disabled,"normal combat and select marked worn item"):finish();return
	bag().clear_wear.pressed.emit()
	var mp_bare=int(bag().stat_values[1].text)
	if not ck(mp_worn==mp_bare+250 and State.record(disk().profile,target).socket.gem==State.MANA_GEM and not disk().profile.inventory.has(State.MANA_GEM),"unequip stops actual mana but no destroyed/refunded gem"):finish();return
	if not ck(select_bag(base) and not bag().wear.disabled,"plain original twin remains selectable"):finish();return
	bag().wear.pressed.emit();ck(int(bag().stat_values[1].text)==mp_bare,"ordinary twin gets no socket mana")
	if not ck(select_bag(target) and not bag().wear.disabled,"select actual socketed marked piece"):finish();return
	bag().wear.pressed.emit();ck(int(bag().stat_values[1].text)==mp_worn and State.record(disk().profile,target).uid==uid,"rewearing original marked piece restores exactly +250")
	ck(click("饰品铺 · 单机试营业") and not merchant().resale.preview(ui.profile,target,1).ok,"marked item cannot be sold to normal shop")
	measures={"catalog":85,"uid":uid,"mana_before":old_mp,"mana_after":new_mp,"mana_advanced":mp_worn,"mana_unworn":mp_bare,"rank":2,"silver":ui.profile.gold}
	finish()
