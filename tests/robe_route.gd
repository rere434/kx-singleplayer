extends "res://tests/bag_purchase_route.gd"
const Robe=preload("res://game/local_robe.gd")
const LiveBattle=preload("res://game/battle_sim.gd")
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-robe-route-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated test save"):done();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):done();return
	var k=2 if "--penglai-male" in OS.get_cmdline_user_args() else 1
	var body_type=1 if k==2 else 0;var role_name="砚山" if k==1 else "听潮"
	var id=str(130+k)+"000";var other=2 if k==1 else 1
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+55000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"normal entry"):done();return
	var c=form(ui.body);c.school_buttons[k].pressed.emit();c.body_buttons[body_type].pressed.emit();c.name_input.text=role_name;c.name_input.text_changed.emit(role_name)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and disk().profile.created_role.school_id==k and ui.profile.gold==0 and click("进入斗法") and click("自动 / 手动"),"real identity, no initial silver, enter ordinary fight"):done();return
	var turns=0
	while ui.sim.result=="" and turns<110:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图") and click("幻兽与装备") and click("装备与战利品"),"one actual ordinary victory funded shop"):done();return
	var pg=bag();var before=int(pg.stat_values[3].text);var second=LiveBattle.new().setup(ui.book);second.start(ui.profile,915);var dmg0=second._damage(second.units.enemy1,second.units.hero1,1)
	if not ck(click("服装商 · 门派衣服"),"visible equipment/robe store"):done();return
	var s=ui.body.find_child("RobeShop",true,false)
	if not ck(s and s.system.loaded and s.system.ids.size()==24 and s.school==k and s.chosen==id and s.shelf_ids().size()==4,"24 source, auto-select own school, four per tab"):done();return
	var shown=[]
	for tab in range(1,7):
		if not s.choices[tab].disabled:s.choices[tab].pressed.emit()
		for x in 4:
			s.shelf_buttons[x].pressed.emit()
			ck(s.system.items[s.chosen].school==tab and not shown.has(s.chosen),"distinct visible item "+s.chosen)
			shown.append(s.chosen)
	ck(shown.size()==24,"all 24 actually reachable with 20-slot native window")
	s.choices[other].pressed.emit()
	ck(s.buy.disabled and not s.system.quote(ui.profile,s.chosen).ok and s.panel_info.text.contains("不属于") and disk().profile.gold==72,"foreign school named, no purchase")
	s.choices[k].pressed.emit();s.shelf_buttons[1].pressed.emit()
	ck(s.system.items[s.chosen].usRequiredLevel==20 and s.buy.disabled and not s.system.quote(ui.profile,s.chosen).ok and disk().profile.gold==72,"unaffordable lv20 source item cannot buy")
	s.shelf_buttons[0].pressed.emit()
	ck(s.panel_info.text.contains("男女均可") and s.system.items[id].name==("阴阳道袍" if k==1 else "清风法衣") and s.system.price(id)==31,"names, sex and 31 price from 5670")
	s.buy.pressed.emit();s.cancel.pressed.emit();ck(disk().profile.gold==72 and s.last_bought=="","cancel changed nothing")
	var cb=s.persist_profile;s.persist_profile=func(_v):return {"ok":false}
	s.buy.pressed.emit();s.confirm.pressed.emit();s.persist_profile=cb
	ck(disk().profile.gold==72 and s.last_bought=="" and not ui.profile.inventory.has(id),"failed write did not debit")
	s.buy.pressed.emit();s.confirm.pressed.emit()
	if not ck(disk().profile.gold==41 and disk().profile.inventory.get(id)==1 and not ui.profile.has(Robe.KEY),"paid item received, not automatically worn"):done();return
	var visual_item=s.icon(id)!=null;s.back.pressed.emit();pg=bag()
	if not ck(pg.selected==id and pg.detail.text.contains("门派衣接原防御") and not pg.wear.disabled,"landing on purchased robe and truthful visual notice"):done();return
	pg.wear.pressed.emit()
	var after=int(pg.stat_values[3].text);var expected=before+roundi(before*.03)+5
	if not ck(after==expected and disk().profile[Robe.KEY].robe==id and pg.armor_slots.robe.disabled==false and disk().profile.inventory[id]==1,"wear, slot, real defense, no deletion"):done();return
	pg._switch_model();ck(pg.armor_slots.robe.disabled and pg.clear_wear.disabled,"cannot equip on companion");pg._switch_model()
	var hold=pg.iron_save;pg.iron_save=func(_v):return {"ok":false}
	pg.clear_wear.pressed.emit();pg.iron_save=hold
	ck(disk().profile[Robe.KEY].robe==id and ui.profile[Robe.KEY].robe==id,"failed unequip not applied")
	pg.armor_slots.robe.pressed.emit();pg.clear_wear.pressed.emit()
	ck(not disk().profile[Robe.KEY].has("robe") and pg.armor_slots.robe.disabled and int(pg.stat_values[3].text)==before and ui.profile.inventory[id]==1,"actual slot removal reversible")
	pg.wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and ui.profile[Robe.KEY].robe==id and ui.profile.gold==41 and click("进入斗法"),"cold rebooted ordinary battle with saved purchase"):done();return
	var b=LiveBattle.new().setup(ui.book);b.start(ui.profile,915);var dmg1=b._damage(b.units.enemy1,b.units.hero1,1)
	ck(ui.sim.units.hero1.def==expected and ui.sim.units.hero2.def==second.units.hero2.def and dmg1<dmg0 and ui.sim.units.hero1.name==role_name,"real combat defense hero1 only; matching seeded hit damage falls")
	stations.append({"name":role_name,"gender_look":ui.profile.created_role.avatar,"school":k,"robe":id,"def_before":before,"def_after":after,"damage_before":dmg0,"damage_after":dmg1,"earned":72,"spent":31,"silver":ui.profile.gold,"owned":ui.profile.inventory[id],"native_item_icon":visual_item,"transaction_actions":turns})
	done()
