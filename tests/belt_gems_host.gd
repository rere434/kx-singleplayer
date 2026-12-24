extends "res://tests/native_gems_host.gd"
const Repairer=preload("res://game/durability_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("BELT_GEMS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func pace(n:int)->void:
	var f=FileAccess.open(Repairer.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"wear_per_victory_raw":n}));f.close()
func no_belt():
	var plain=ui.profile.duplicate(true);plain.armor_worn_v1.erase("belt");return model(plain)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-belt-gems-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"real fresh normal character"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var base="160000";var next="160010"
	if not ck(await launch_new() and await duel() and open_bag() and click("防具商 · 鞋与腰带"),"first real normal victory, original armor shop"):finish();return
	var shop=merchant()
	if not ck(shop!=null and shop.system.items[base].name=="缨络束带" and buy_id(shop,base) and buy_id(shop,base) and int(disk().profile.gold)==10,"two genuine belts bought31 each"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(base) and not bag().wear.disabled and bag().detail.text.contains("45.0/45.0"),"actual original belt durability450->45 display"):finish();return
	bag().wear.pressed.emit()
	if not ck(ui.book.armor.worn(disk().profile,"belt")==base and click("返回探索") and await duel() and open_bag() and State.wear_lost(disk().profile,base)==10,"default actual ordinary victory wears only equipped belt"):finish();return
	var uid=int(State.record(ui.profile,base).uid);var pg=open_socket()
	if not ck(pg!=null and pg.system.facts.belt_items.size()==8 and pg.system.facts.items.size()==85 and pg.system.facts.materials.has("8001013") and choose(pg,base) and set_gem(pg,"8001013"),"eight original belts, actual original life category offered; existing accessory catalogue unchanged"):finish();return
	if not ck(perform(pg,pg.drill_button) and perform(pg,pg.open_button) and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(disk().profile,base).socket.gem=="8001013" and State.record(disk().profile,base).uid==uid and State.wear_lost(ui.profile,base)==10,"earned first hole and real +500 life, same wear UID"):finish();return
	if not ck(click("返回人物背包") and select_bag(base) and bag().detail.text.contains("生命上限 +500") and click("返回探索") and click("进入斗法"),"real character bag displays +500 and ordinary battle starts"):finish();return
	var before=no_gems(base);var hp0=int(before.units.hero1.max_hp);var hp1=int(ui.sim.units.hero1.max_hp)
	if not ck(hp1==hp0+500 and ui.sim.units.hero1.def==before.units.hero1.def and ui.sim.units.hero2.max_hp==before.units.hero2.max_hp,"actual life increase only on wearer and native defense preserved"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag(),"third normal win earns second drill"):finish();return
	pg=open_socket()
	if not ck(choose(pg,base) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and State.record(disk().profile,base).socket.spirit==24000,"true second hole on belt, first stone intact"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"fourth natural victory funds second stone"):finish();return
	pg=open_socket()
	if not ck(choose(pg,base) and set_gem(pg,"8001016"),"select real speed stone for alternate allowed slot"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(disk().profile,base).socket.gem2=="8001016" and State.record(disk().profile,base).socket.gem=="8001013" and int(disk().profile.inventory[base])==2,"both independent gem attributes (HP & SPD), spare stays ordinary"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"actual two-hole normal fight"):finish();return
	before=no_gems(base);var normal_spd=int(before.units.hero1.spd);var with_spd=int(ui.sim.units.hero1.spd)
	if not ck(ui.sim.units.hero1.max_hp==before.units.hero1.max_hp+500 and with_spd==normal_spd+50 and await auto_win() and click("返回地图") and open_bag(),"true attack order speed+50 and HP+500 coexist in actual combat"):finish();return
	pg=open_socket()
	if not ck(choose(pg,base) and set_gem(pg,"8001015") and perform(pg,pg.gem_button) and not pg.replace_button.disabled,"normal earnings buy high life stone; same/higher legal replace"):finish();return
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.replace_button.pressed.emit()
	ck(pg.confirm.visible and pg.detail.text.contains("销毁原初级生命宝石") and bytes==FileAccess.get_file_as_bytes(SLOT),"destructive replacement explicitly confirmed and no early write")
	pg.confirm.pressed.emit()
	if not ck(State.record(disk().profile,base).socket.gem=="8001015" and State.record(disk().profile,base).socket.gem2=="8001016" and not disk().profile.inventory.has("8001013") and not disk().profile.inventory.has("8001015"),"high life replaces low item exactly; no refund or copy"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and click("进入斗法"),"real high-life ordinary battle"):finish();return
	if not ck(ui.sim.units.hero1.max_hp==no_gems(base).units.hero1.max_hp+1000 and ui.sim.units.hero1.spd==no_gems(base).units.hero1.spd+50 and await auto_win() and click("返回地图"),"actual high life +1000 and speed +50, both survive normal battle"):finish();return
	while int(ui.profile.level)<20 and int(ui.profile.wins)<21:
		if not ck(await duel(),"natural normal win to Lv20 "+str(int(ui.profile.wins))):finish();return
	if not ck(int(ui.profile.level)>=20 and open_bag(),"natural Lv20 with default character XP, not a seeded test level"):finish();return
	var forge=open_forge();var old_wear=State.wear_lost(ui.profile,base);var old_gold=int(ui.profile.gold)
	if not ck(forge!=null and select_id(forge,base) and forge.system.target(base)==next and not forge.upgrade.disabled,"legitimate original defense belt level route Lv1→Lv20"):finish();return
	var fee=int(forge.system.fee(base));forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==next and int(disk().profile.gold)==old_gold-fee and State.record(disk().profile,next).uid==uid and State.record(disk().profile,next).socket.gem=="8001015" and State.record(disk().profile,next).socket.gem2=="8001016" and State.wear_lost(disk().profile,next)==old_wear and State.record(disk().profile,base).is_empty() and int(disk().profile.inventory[base])==1 and ui.book.armor.worn(disk().profile,"belt")==next,"upgrade same physical belt UID and both holes wear in same slot, old ordinary twin unchanged"):finish();return
	if not ck(click("返回人物背包") and select_bag(next) and bag().detail.text.contains("生命上限 +1000") and bag().detail.text.contains("敏捷 +50"),"actual upgraded bag shows both stones"):finish();return
	bag().clear_wear.pressed.emit()
	var no_h=int(bag().stat_values[0].text)
	if not ck(select_bag(base) and not bag().wear.disabled,"original unmarked duplicate still owned"):finish();return
	bag().wear.pressed.emit()
	if not ck(int(bag().stat_values[0].text)==no_h and State.record(ui.profile,base).is_empty() and select_bag(next) and not bag().wear.disabled,"plain same origin twin gains no high life; upgraded marked belt kept"):finish();return
	bag().wear.pressed.emit()
	if not ck(int(bag().stat_values[0].text)==no_h+1000 and click("返回探索") and await reload_host() and click("进入斗法"),"rewear exact upgraded UID and cold start normal battle"):finish();return
	var intact_hp=int(ui.sim.units.hero1.max_hp);var intact_def=int(ui.sim.units.hero1.def);var intact_speed=int(ui.sim.units.hero1.spd);var reference=no_belt()
	if not ck(intact_hp==reference.units.hero1.max_hp+1000 and intact_def>reference.units.hero1.def and intact_speed==reference.units.hero1.spd+50,"cold same belt defense, HP and speed positive"):finish();return
	# The normal progression above used untouched default growth. Accelerate only wear now.
	pace(600)
	if not ck(await auto_win() and click("返回地图") and State.wear_lost(disk().profile,next)==500 and click("进入斗法"),"one deliberately accelerated ordinary settlement causes actual new belt zero durability"):finish();return
	reference=no_belt();var broken_hp=int(ui.sim.units.hero1.max_hp);var broken_def=int(ui.sim.units.hero1.def);var broken_spd=int(ui.sim.units.hero1.spd)
	if not ck(broken_hp==reference.units.hero1.max_hp and broken_def==reference.units.hero1.def and broken_spd==reference.units.hero1.spd and await auto_win() and click("返回地图") and open_bag() and select_bag(next) and bag().detail.text.contains("失效"),"broken actual belt loses original defense and both socket bonuses, visibly still owned"):finish();return
	bag().clear_wear.pressed.emit()
	if not ck(bag().wear.disabled and ui.book.armor.worn(ui.profile,"belt")=="" and click("防具商 · 鞋与腰带"),"zero cannot re-equip, armor shop available"):finish();return
	shop=merchant();ck(not shop.resale.preview(ui.profile,next,1).ok,"even unequipped marked belt with gems cannot be ordinarily resold")
	if not ck(click("修理"),"defense shop actual repair entry"):finish();return
	var ordinary=shop.repair_view
	if not ck(is_instance_valid(ordinary) and ordinary.ordinary_shop and choose(ordinary,next) and ordinary.normal_button.disabled and not ordinary.special_button.visible and click("返回防具商") and click("返回人物背包") and click("装备修理 · 耐久"),"closed native ordinary counter, broken item needs the separate local specialist"):finish();return
	pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(pg!=null and choose(pg,next) and pg.normal_button.disabled and not pg.special_button.disabled and perform(pg,pg.special_button),"actual broken white belt special takes earned fee without an ore purchase"):finish();return
	if not ck(State.record(disk().profile,next).uid==uid and State.wear_lost(disk().profile,next)==0 and State.record(disk().profile,next).socket.gem=="8001015" and State.record(disk().profile,next).socket.gem2=="8001016" and not disk().profile.inventory.has(State.GOLD_ORE),"special same physical belt, both gems intact, no ore spent or granted"):finish();return
	pace(10)
	if not ck(click("返回人物背包") and select_bag(next) and not bag().wear.disabled,"real repaired belt can be worn again"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold restart after actual repair"):finish();return
	reference=no_belt();var fixed_hp=int(ui.sim.units.hero1.max_hp);var fixed_def=int(ui.sim.units.hero1.def);var fixed_spd=int(ui.sim.units.hero1.spd)
	ck(fixed_hp==reference.units.hero1.max_hp+1000 and fixed_def>reference.units.hero1.def and fixed_spd==reference.units.hero1.spd+50,"all restored actual direct stats in cold battle")
	measures={"source_belts":8,"uid":uid,"first_hp_before":hp0,"first_hp_after":hp1,"speed_before":normal_spd,"speed_after":with_spd,"forge_fee":fee,"upgraded_wear":old_wear,"intact_hp":intact_hp,"intact_def":intact_def,"intact_speed":intact_speed,"broken_hp":broken_hp,"broken_def":broken_def,"broken_speed":broken_spd,"repaired_hp":fixed_hp,"repaired_def":fixed_def,"repaired_speed":fixed_spd,"level":ui.profile.level,"wins":ui.profile.wins}
	finish()
