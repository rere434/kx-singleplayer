extends "res://tests/socket_host.gd"
const Repair=preload("res://game/durability_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("DURABILITY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func pace(n:int)->void:
	var f=FileAccess.open(Repair.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"wear_per_victory_raw":n}));f.close()
func open_repair():
	if not click("装备修理 · 耐久"):return null
	return ui.body.find_child("RepairSmith",true,false)
func model(p:Dictionary):
	var s=Sim.new().setup(ui.book);s.start(p,91);return s
func full_model(id:String):
	var healthy=ui.profile.duplicate(true);healthy[State.KEY].pieces[id].wear=0;return model(healthy)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-durability-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh real isolated character"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility test"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var base="121000";var plain="120000"
	pace(0)
	if not ck(await launch_new() and await duel() and open_bag() and click("饰品铺 · 单机试营业"),"first real victory; setup speed override disables incidental wear"):finish();return
	var shop=merchant()
	if not ck(shop!=null and buy_id(shop,base) and buy_id(shop,base),"two naturally bought cuffs"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(base) and not bag().wear.disabled and bag().detail.text.contains("80.0/80.0"),"original full durability 800->80.0 in bag"):finish();return
	bag().wear.pressed.emit();var add=open_add()
	if not ck(choose(add,base) and stone(add) and add_stone(add) and State.record(ui.profile,base).rank==1 and int(ui.profile.gold)==2,"naturally earned actual stone, +1"):finish();return
	var uid=int(State.record(ui.profile,base).uid)
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and int(ui.profile.gold)==74 and open_bag(),"second ordinary win buys tools"):finish();return
	var socket=open_socket()
	if not ck(choose(socket,base) and perform(socket,socket.drill_button) and perform(socket,socket.gem_button) and perform(socket,socket.open_button) and perform(socket,socket.inlay_button) and int(disk().profile.gold)==0,"actual gem and opening material transaction"):finish();return
	pace(400)
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and State.record(disk().profile,base).wear==400 and int(disk().profile.inventory[base])==2 and open_bag(),"third actual win loses 40/80 only on worn UID"):finish();return
	var pg=open_repair()
	if not ck(pg!=null and pg.system.facts.items.size()==85 and pg.art.diagnostics.Pack_BG.loaded and choose(pg,base) and pg.inset.text.contains("40.0/80.0") and not pg.normal_button.disabled and pg.special_button.disabled,"actual normal repair panel and exact 85 qualified forms"):finish();return
	var old=FileAccess.get_file_as_bytes(SLOT)
	pg.normal_button.pressed.emit();ck(pg.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"normal preview no write");pg.cancel.pressed.emit();ck(old==FileAccess.get_file_as_bytes(SLOT),"normal cancel unchanged")
	pg.normal_button.pressed.emit();var writer=pg.persist_profile;pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer;ck(old==FileAccess.get_file_as_bytes(SLOT),"normal write failure unchanged")
	pg.normal_button.pressed.emit();var token=pg.token;pg.confirm.pressed.emit();print("REPAIR_COMMIT ",pg.status.text)
	if not ck(State.record(disk().profile,base).wear==0 and int(disk().profile.gold)==32 and State.record(disk().profile,base).uid==uid and State.record(disk().profile,base).socket.gem==State.MANA_GEM,"actual ordinary repair 40 earned silver, material and UID unchanged"):finish();return
	old=FileAccess.get_file_as_bytes(SLOT);ck(not pg.system.commit(ui.profile,token,writer).ok and old==FileAccess.get_file_as_bytes(SLOT),"duplicate repair refused")
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and await duel() and State.record(disk().profile,base).wear==800 and State.record(disk().profile,base).rank==1,"two further normal wins reach true zero durability"):finish();return
	if not ck(click("进入斗法"),"broken worn equipment still permits normal battle"):finish();return
	var healthy=full_model(base);var damaged_atk=ui.sim.units.hero1.atk;var damaged_mp=ui.sim.units.hero1.max_mp;var normal_atk=healthy.units.hero1.atk;var normal_mp=healthy.units.hero1.max_mp
	if not ck(damaged_atk<normal_atk and damaged_mp+250==normal_mp and ui.sim.units.hero2.atk==healthy.units.hero2.atk and ui.sim.units.hero2.max_mp==healthy.units.hero2.max_mp,"real zero durability disables entire base+addition+gem for owner only"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and select_bag(base) and bag().detail.text.contains("失效") and not bag().clear_wear.disabled,"actual worn zero item visibly broken and removable"):finish();return
	bag().clear_wear.pressed.emit()
	if not ck(bag().wear.disabled and Gear.worn(disk().profile,"wrist")=="" and int(disk().profile.inventory[base])==2,"broken item refuses re-equip, no destruction or duplicated spare"):finish();return
	if not ck(click("饰品铺 · 单机试营业"),"real merchant entry"):finish();return
	shop=merchant()
	if not ck(click("修理"),"native-style merchant repair entrance"):finish();return
	var ordinary=shop.repair_view
	if not ck(is_instance_valid(ordinary) and ordinary.ordinary_shop and choose(ordinary,base) and ordinary.normal_button.disabled and not ordinary.special_button.visible and click("返回饰品铺") and click("返回人物背包") and click("装备修理 · 耐久"),"closed native ordinary counter, broken item needs the separate local specialist"):finish();return
	pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(choose(pg,base) and pg.normal_button.disabled and not pg.special_button.disabled and not pg.ore_button.disabled,"zero rejects normal; native grade zero needs only wages, not a mineral"):finish();return
	if not ck(perform(pg,pg.ore_button) and disk().profile.inventory.get(State.GOLD_ORE)==1 and not pg.special_button.disabled,"one true gold ore purchased separately and not required for this grade"):finish();return
	old=FileAccess.get_file_as_bytes(SLOT);pg.special_button.pressed.emit();ck(pg.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"special preview untouched")
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	# writer was bound to the former repair scene's same expected mode and root, not that freed page.
	ck(old==FileAccess.get_file_as_bytes(SLOT) and disk().profile.inventory.get(State.GOLD_ORE)==1,"special write failure no debit")
	if not ck(perform(pg,pg.special_button) and disk().profile.inventory.get(State.GOLD_ORE)==1 and State.record(disk().profile,base).wear==0 and State.record(disk().profile,base).rank==1 and State.record(disk().profile,base).socket.gem==State.MANA_GEM and State.record(disk().profile,base).uid==uid,"special 100% repairs exactly same UID, stone and gem intact"):finish();return
	if not ck(click("返回人物背包") and select_bag(base) and not bag().wear.disabled,"now repair restores wear permission"):finish();return
	bag().wear.pressed.emit();pace(0)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold restart real actual ordinary battle"):finish();return
	var atk=ui.sim.units.hero1.atk;var mp=ui.sim.units.hero1.max_mp
	var same=ui.profile.duplicate(true);same[State.KEY].pieces[base].wear=800;var sim_bad=model(same)
	if not ck(atk>sim_bad.units.hero1.atk and mp==sim_bad.units.hero1.max_mp+250 and model(ui.profile).units.hero1.atk==atk,"100% repaired stats in actual later real battle"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and click("饰品铺 · 单机试营业"),"real post-repair win"):finish();return
	shop=merchant()
	ck(not shop.resale.preview(ui.profile,base,1).ok,"enhanced repaired item still protected resale")
	if not ck(buy_id(shop,plain) and buy_id(shop,plain),"two ordinary new purple cuffs bought"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(plain) and not bag().wear.disabled,"plain item equip with no marker"):finish();return
	bag().wear.pressed.emit();pace(100)
	if not ck(click("返回探索") and await duel() and State.pure_wear(ui.profile,plain) and State.wear_lost(ui.profile,plain)==100 and int(disk().profile.inventory[plain])==2 and open_bag() and select_bag(plain),"actual worn plain instance gets one UID, other twin unaffected"):finish();return
	bag().clear_wear.pressed.emit()
	if not ck(click("饰品铺 · 单机试营业"),"actual ordinary vendor to sell pure wear mark"):finish();return
	shop=merchant();var ix=shop.bag_ids.find(plain);shop.page_index=ix/40;shop.refresh();shop.bag_buttons[ix%40].pressed.emit()
	var q=shop.resale.preview(ui.profile,plain,1);var cash=int(ui.profile.gold)
	if not ck(q.ok and q.wear_mark.uid==State.record(ui.profile,plain).uid and q.total<q.unit and q.message.contains("标记磨损件") and not shop.sell.disabled,"quote identifies selected used physical piece and proportionally lowered price"):finish();return
	shop.sell.pressed.emit();ck(shop.sale_confirm.visible,"ordinary resale asks confirmation of selected UID");shop.sale_confirm.pressed.emit()
	ck(int(disk().profile.inventory[plain])==1 and State.record(disk().profile,plain).is_empty() and int(disk().profile.gold)==cash+q.total and State.record(disk().profile,base).uid==uid,"sale consumes exactly one marked used item and leaves ordinary spare")
	measures={"source_rows":85,"uid":uid,"max_original":800,"normal_fee":40,"purchased_optional_ore_silver":50,"special_ore_consumed":0,"special_fee":20,"zero_attack":damaged_atk,"zero_mana":damaged_mp,"same_level_full_attack":normal_atk,"same_level_full_mana":normal_mp,"repaired_actual_atk":atk,"repaired_actual_mana":mp,"repaired_vs_zero_attack":atk-sim_bad.units.hero1.atk,"repaired_vs_zero_mana":mp-sim_bad.units.hero1.max_mp,"worn_resale":q.total,"ordinary_resale":q.unit,"wins":ui.profile.wins}
	finish()
