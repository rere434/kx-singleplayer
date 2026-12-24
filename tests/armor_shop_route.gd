extends "res://tests/bag_purchase_route.gd"
const Armor=preload("res://game/local_armor.gd")
const WorldSim=preload("res://game/battle_sim.gd")
func buy_id(s,id):
	s.shelf_buttons[s.system.ids.find(id)].pressed.emit()
	if s.buy.disabled:return false
	s.buy.pressed.emit();s.confirm.pressed.emit()
	return s.last_bought==id
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-armor-route-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated disk"):done();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):done();return
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+55000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real beginning"):done();return
	var cm=form(ui.body);cm.school_buttons[1].pressed.emit();cm.body_buttons[0].pressed.emit();cm.name_input.text="行履";cm.name_input.text_changed.emit("行履")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and click("进入斗法") and click("自动 / 手动"),"fresh named character ordinary battle"):done();return
	var turns=0
	while ui.sim.result=="" and turns<100:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图") and click("幻兽与装备") and click("装备与战利品"),"one paid victory through actual UI"):done();return
	var pg=bag();var base=int(pg.stat_values[3].text);var agi=int(pg.stat_values[4].text)
	var sim0=WorldSim.new().setup(ui.book);sim0.start(ui.profile,91);var enemy=sim0.units.enemy1;var no_armor=sim0._damage(enemy,sim0.units.hero1,1.0)
	if not ck(click("防具商 · 鞋与腰带"),"visible ordinary armor vendor"):done();return
	var s=ui.body.find_child("ArmorShop",true,false)
	if not ck(s.system.loaded and s.system.ids.size()==16 and s.shelf_buttons.size()==20 and s.system.store_name=="防具商","16 real rows on regular store grid"):done();return
	var boots="181000";var belt="160000";var quick="180000";var expensive="181010"
	ck(s.system.price(boots)==31 and s.system.items[boots].name=="香蒲草履" and s.system.display_stats(boots)=="防御 +2%、+4","boot name/31/defense")
	ck(s.system.items[quick].name=="菖蒲草履" and s.system.display_stats(quick)=="敏捷 +1%、+3","sensitivity uses flat column 7 not 4")
	ck(s.system.items[belt].slot=="belt" and s.system.items[boots].slot=="boots","validated labels support separate slots")
	s.shelf_buttons[1].pressed.emit();ck(s.buy.disabled and not s.system.quote(ui.profile,expensive).ok and disk().profile.gold==72,"higher-level expensive blocked without payment")
	s.shelf_buttons[0].pressed.emit();s.buy.pressed.emit();s.cancel.pressed.emit();ck(ui.profile.gold==72 and not ui.profile.inventory.has(boots),"cancel is inert")
	var write=s.persist_profile;s.persist_profile=func(_p):return {"ok":false}
	s.buy.pressed.emit();s.confirm.pressed.emit();s.persist_profile=write
	ck(disk().profile.gold==72 and not disk().profile.inventory.has(boots) and s.last_bought=="","failed save preserved real bag/gold")
	if not ck(buy_id(s,boots) and ui.profile.gold==41 and ui.profile.inventory.get(boots)==1 and not ui.profile.has(Armor.KEY),"buy does not auto-equip"):done();return
	s.back.pressed.emit();pg=bag()
	if not ck(pg.selected==boots and pg.detail.text.contains("香蒲草履") and pg.detail.text.contains("无已核实") and not pg.wear.disabled,"own from exact source; no invented graphic"):done();return
	pg.wear.pressed.emit();var one=int(pg.stat_values[3].text);var exp1=base+roundi(base*0.02)+4
	ck(one==exp1 and disk().profile[Armor.KEY].boots==boots and disk().profile.inventory[boots]==1,"wear/source/defense/disk; item retained")
	# An unauthorized failed save during unequip must leave both RAM and disk unchanged.
	var old=pg.iron_save;pg.iron_save=func(_p):return {"ok":false}
	pg.clear_wear.pressed.emit();pg.iron_save=old
	ck(ui.profile[Armor.KEY].boots==boots and disk().profile[Armor.KEY].boots==boots,"failed unequip not applied")
	if not ck(click("防具商 · 鞋与腰带"),"reopen vendor"):done();return
	s=ui.body.find_child("ArmorShop",true,false)
	if not ck(buy_id(s,belt) and ui.profile.gold==10,"second real purchase"):done();return
	s.back.pressed.emit();pg=bag();pg.wear.pressed.emit();var combined=int(pg.stat_values[3].text)
	ck(combined==base+roundi(base*0.04)+8 and int(pg.stat_values[4].text)==agi and pg.armor_slots.belt.disabled==false and pg.armor_slots.boots.disabled==false,"distinct slots and combined once-rounded defensive bonus")
	pg.armor_slots.boots.pressed.emit();pg.clear_wear.pressed.emit()
	ck(int(pg.stat_values[3].text)==exp1 and ui.profile.inventory[boots]==1 and not disk().profile[Armor.KEY].has("boots"),"remove returns to one piece and does not delete item")
	pg.wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and ui.profile.gold==10 and ui.profile[Armor.KEY].size()==2 and click("进入斗法"),"restart preserves items, money, two equipped slots; ordinary battle"):done();return
	ck(ui.sim.units.hero1.name=="行履" and ui.sim.units.hero1.def==combined and ui.sim.units.hero2.def==sim0.units.hero2.def,"first hero only, actual next ordinary fight picked up both")
	var sim1=WorldSim.new().setup(ui.book);sim1.start(ui.profile,91);var with_armor=sim1._damage(sim1.units.enemy1,sim1.units.hero1,1.0)
	ck(with_armor<no_armor,"matched seed & same attack causes less damage, not HUD-only")
	stations.append({"raw_first_win_turns":turns,"gold":ui.profile.gold,"base_def":base,"one_def":one,"both_def":combined,"same_seed_damage_unarmored":no_armor,"same_seed_damage_armored":with_armor,"owned":ui.profile.inventory.duplicate(),"actual_equipped":ui.profile[Armor.KEY].duplicate()})
	# Second honest victory finances two agility alternatives and proves same-slot replacement.
	if not ck(click("自动 / 手动"),"enter auto in second ordinary fight"):done();return
	var turns2=0
	while ui.sim.result=="" and turns2<110:ui.auto_t.timeout.emit();turns2+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==82 and click("返回地图") and click("幻兽与装备") and click("装备与战利品") and click("防具商 · 鞋与腰带"),"second real win pays second set"):done();return
	s=ui.body.find_child("ArmorShop",true,false)
	if not ck(buy_id(s,quick) and buy_id(s,"161000") and disk().profile.gold==20,"both alternate fittings bought from 2 earned victories"):done();return
	var icons=s.diagnostics.stock_icons.loaded_ids.duplicate();s.back.pressed.emit();pg=bag()
	var base2=WorldSim.new().setup(ui.book);var naked=ui.profile.duplicate(true);naked.erase(Armor.KEY);base2.start(naked,91)
	var def2=int(base2.units.hero1.def);var spd2=int(base2.units.hero1.spd)
	for id in [quick,"161000"]:
		pg.cells[pg.owned.find(id)].pressed.emit();pg.wear.pressed.emit()
	ck(disk().profile[Armor.KEY]=={"boots":quick,"belt":"161000"} and ui.profile.inventory[boots]==1 and ui.profile.inventory[belt]==1,"same-slot exchange kept original two in bag")
	ck(int(pg.stat_values[3].text)==def2 and int(pg.stat_values[4].text)==spd2+roundi(spd2*0.03)+6,"agility %4 + flat7 combined once with growth; no defense retention")
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"reopen with speed footwear and belt"):done();return
	ck(ui.sim.units.hero1.spd==spd2+roundi(spd2*0.03)+6 and ui.sim.units.hero1.def==def2,"actual third ordinary fight has only speed bonus")
	stations.append({"second_win_actions":turns2,"actual_speed_before":spd2,"actual_speed_equipped":ui.sim.units.hero1.spd,"actual_def_when_swapped":ui.sim.units.hero1.def,"silver":ui.profile.gold,"icons_in_local_root":icons,"replacement":ui.profile[Armor.KEY].duplicate()})
	done()
