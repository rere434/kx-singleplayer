extends "res://tests/ordinary_capture_host.gd"
const Forge=preload("res://game/equipment_forge.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Wear=preload("res://game/local_armor.gd")
const Sim=preload("res://game/battle_sim.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_FORGE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"example":measures}));quit(0 if failures.is_empty() else 1)
func buy_id(s,id:String)->bool:
	var ix=s.system.ids.find(id)
	if ix<0:return false
	s.shelf_buttons[ix].pressed.emit()
	if s.buy.disabled:return false
	s.buy.pressed.emit();s.confirm.pressed.emit()
	return s.last_bought==id
func bag():
	for b in ui.body.find_children("*","VBoxContainer",true,false):
		if b.has_method("_set_model"):return b
	return null
func duel()->bool:
	return click("进入斗法") and await auto_win() and click("返回地图")
func open_bag()->bool:return click("幻兽与装备") and click("装备与战利品")
func open_forge():
	if not click("等级锻造 · 装备升阶"):return null
	return ui.body.find_child("EquipmentForge",true,false)
func select_id(page,id:String)->bool:
	var ix=page.ids.find(id)
	if ix<0:return false
	page.page=ix/40;page.refresh();page.bag_buttons[ix%40].pressed.emit()
	return page.chosen==id
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-forge-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"safe fresh isolated char"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and await duel() and int(disk().profile.gold)==72 and open_bag() and click("饰品铺 · 单机试营业"),"real named character first victory earns72, open real jewelry shop"):finish();return
	var shop=view(ui.body,"back_requested")
	# The actual shop has stock controls (body's first arbitrary child isn't used).
	shop=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in node:shop=node;break
	var src="121000";var target="121010";var boot="181000";var new_boot="181010"
	if not ck(shop!=null and buy_id(shop,src) and int(disk().profile.inventory[src])==1,"actual first item from licensed 17-row shelf"):finish();return
	shop.back.pressed.emit()
	var pg=bag()
	if not ck(pg!=null and pg.selected==src and not pg.wear.disabled,"existing item purchase select-and-wear"):finish();return
	pg.wear.pressed.emit()
	if not ck(Gear.worn(ui.profile,"wrist")==src,"base snow cuff equipped on current actual profile"):finish();return
	var forge=open_forge()
	if not ck(forge!=null and forge.system.routes.size()==23 and forge.diagnostics.Equip_UpgradeBG.loaded and forge.diagnostics.Pack_BG.loaded and forge.upgrade.icon!=null and select_id(forge,src),"23 supported adjacent low-grade routes; exact loaded upgrade/bag art; choose held item"):finish();return
	ck(forge.system.goods[src].name=="雪绒护腕" and forge.system.goods[target].name=="天雷护腕" and forge.system.routes[src]==target and not forge.system.routes.has("8003000"),"source and target are exact current wardrobe rows, not inferred from names/materials")
	ck(forge.upgrade.disabled and forge.system.preview(ui.profile,src).code=="level","before level15 player cannot make unwearable target")
	var before=disk().profile;forge.upgrade.pressed.emit();ck(disk().profile==before and forge.token==0,"disabled click not a mutation")
	if not ck(click("返回人物背包") and click("返回探索"),"leave forge to regular exploration"):finish();return
	for i in 4:
		if not ck(await duel(),"earn ordinary victory "+str(i+2)):finish();return
	if not ck(int(ui.profile.level)==15 and int(ui.profile.wins)==5 and open_bag(),"five real wins, level15 naturally"):finish();return
	var old_sim=Sim.new().setup(ui.book);old_sim.start(ui.profile,91)
	var old_atk=int(old_sim.units.hero1.atk);var gold=int(ui.profile.gold)
	var old_dmg=old_sim._damage(old_sim.units.hero1,old_sim.units.enemy1,1.0)
	forge=open_forge()
	if not ck(forge!=null and select_id(forge,src) and not forge.upgrade.disabled and forge.system.fee(src)==40 and forge.detail.text.contains("攻击 +4% / +7"),"real stored cuff selected, exact target preview and local fee"):finish();return
	var saved=FileAccess.get_file_as_bytes(SLOT);forge.upgrade.pressed.emit();var a=forge.token
	ck(a>0 and forge.confirm.visible and FileAccess.get_file_as_bytes(SLOT)==saved and ui.profile.gold==gold,"quote discloses one equipment+40 silver, no premature change")
	forge.cancel.pressed.emit()
	ck(not forge.system.commit(ui.profile,a,forge.persist_profile).ok and saved==FileAccess.get_file_as_bytes(SLOT),"cancelled receipt cannot commit")
	forge.upgrade.pressed.emit();var writer=forge.persist_profile
	forge.persist_profile=func(_p):return {"ok":false}
	forge.confirm.pressed.emit()
	forge.persist_profile=writer
	ck(forge.status.text.contains("存档失败") and saved==FileAccess.get_file_as_bytes(SLOT) and ui.profile.gold==gold and ui.profile.inventory.get(src)==1 and Gear.worn(ui.profile,"wrist")==src and not ui.profile.inventory.has(target),"failed writer keeps original item, equipped slot, balance")
	forge.upgrade.pressed.emit();var ticket=forge.token
	if not ck(ticket>0 and forge.confirm.visible,"transaction retry is a fresh visible quote"):finish();return
	forge.confirm.pressed.emit()
	if not ck(forge.latest==target and not ui.profile.inventory.has(src) and int(ui.profile.inventory[target])==1 and Gear.worn(ui.profile,"wrist")==target and int(disk().profile.gold)==gold-40,"real upgrade consumes1, creates true target1, auto-replaces already worn slot, writes once: "+forge.status.text):finish();return
	var already=FileAccess.get_file_as_bytes(SLOT)
	ck(not forge.system.commit(ui.profile,ticket,forge.persist_profile).ok and already==FileAccess.get_file_as_bytes(SLOT),"repeat confirm no duplicate or gold debit")
	if not ck(click("返回人物背包") and bag().owned.has(target),"actual equipped target in ordinary bag"):finish();return
	if not ck(click("返回探索") and await reload_host() and Gear.worn(ui.profile,"wrist")==target and click("进入斗法"),"cold restart actual saved gear and normal battle"):finish();return
	var cur_atk=int(ui.sim.units.hero1.atk);var new_sim=Sim.new().setup(ui.book);new_sim.start(ui.profile,91);var dmg=new_sim._damage(new_sim.units.hero1,new_sim.units.enemy1,1.0)
	ck(cur_atk>old_atk and cur_atk==int(new_sim.units.hero1.atk) and dmg>old_dmg and old_sim.units.hero2.atk==ui.sim.units.hero2.atk,"new actual first hero atk and same seed damage; other hero unaffected")
	measures={"from":src,"to":target,"old_atk":old_atk,"new_atk":cur_atk,"old_damage":old_dmg,"new_damage":dmg,"wins_after_wrist":ui.profile.wins,"paid":40}
	if not ck(await auto_win() and click("返回地图"),"actual combat after first upgrade won normally"):finish();return
	for i in 3:
		if not ck(await duel(),"earned later ordinary victory "+str(i+7)):finish();return
	if not ck(int(ui.profile.level)==17 and open_bag() and click("防具商 · 鞋与腰带"),"9th genuine win unlocks next defense boots level17"):finish();return
	shop=ui.body.find_child("ArmorShop",true,false)
	if not ck(shop!=null and buy_id(shop,boot) and buy_id(shop,boot) and int(ui.profile.inventory[boot])==2,"two original boots bought independently in source catalog"):finish();return
	shop.back.pressed.emit();pg=bag();pg.wear.pressed.emit()
	var defense_before=Sim.new().setup(ui.book);defense_before.start(ui.profile,91)
	var hp_dmg=defense_before._damage(defense_before.units.enemy1,defense_before.units.hero1,1.0)
	var gold2=int(ui.profile.gold)
	forge=open_forge()
	if not ck(forge!=null and select_id(forge,boot) and forge.system.routes[boot]==new_boot and forge.system.fee(boot)==57,"actual level17 armor row and local 57 fee"):finish();return
	forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==new_boot and int(ui.profile.inventory[boot])==1 and int(ui.profile.inventory[new_boot])==1 and ui.profile[Wear.KEY].boots==new_boot and int(disk().profile.gold)==gold2-57,"only one selected equipped piece count consumed; spare exact old boots retained: "+forge.status.text):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"second upgrade, reload and next live ordinary battle"):finish();return
	var after=Sim.new().setup(ui.book);after.start(ui.profile,91)
	var now_dmg=after._damage(after.units.enemy1,after.units.hero1,1.0)
	ck(ui.sim.units.hero1.def>defense_before.units.hero1.def and ui.sim.units.hero1.def==after.units.hero1.def and now_dmg<hp_dmg and ui.sim.units.hero2.def==defense_before.units.hero2.def,"real defense bonus, matched-seed incoming damage reduced, teammate unchanged")
	measures["def_before"]=defense_before.units.hero1.def;measures["def_after"]=after.units.hero1.def;measures["incoming_old"]=hp_dmg;measures["incoming_new"]=now_dmg;measures["spare_old_boots"]=ui.profile.inventory[boot];measures["later_wins"]=ui.profile.wins
	finish()
