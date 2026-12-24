extends "res://tests/full_gear_addition_host.gd"
# Continue only the exact completed isolated M43A high-level host fixture.
# No new level, money or item injection; all subsequent jewelry paid normally.
func finish():
	if is_instance_valid(ui):ui.free()
	print("HIGH_ACCESSORY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func buy_inlay(pg,id,gem:String,hole:int=1)->bool:
	if not choose(pg,id) or not set_gem(pg,gem):return false
	if hole==2:pg.second_slot.pressed.emit()
	return perform(pg,pg.gem_button) and perform(pg,pg.inlay_button)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-high-accessory-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated checkpoint copy only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile
	if not ck(int(old.level)==131 and int(old.wins)==3 and int(old.gold)==25208 and old.armor_worn_v1.robe=="133081" and State.record(old,"133081").uid==1 and State.record(old,"133081").rank==1 and State.wear_lost(old,"133081")==20,"exact verified M43A fixture after actual three victories"):finish();return
	if not ck(await start_host() and open_bag() and click("饰品铺 · 单机试营业"),"real high fixture cold startup and original jewelry vendor"):finish();return
	var id="121030";var graded="121031";var next="121041";var shop=merchant()
	if not ck(shop!=null and shop.system.ids.size()==17 and buy_id(shop,id) and buy_id(shop,id) and ui.profile.inventory[id]==2 and not shop.system.items.has(next),"two exact Lv55 original wrists, no fake high stock"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(id) and not bag().wear.disabled,"own ordinary actual wrist selected"):finish();return
	bag().wear.pressed.emit()
	var pg=open_socket()
	if not ck(choose(pg,id) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and buy_inlay(pg,id,"8001012") and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and buy_inlay(pg,id,"8001021",2) and click("返回人物背包"),"original two purchased sockets, high experience10% and mana500"):finish();return
	var add=open_add()
	if not ck(add!=null and add_stone(add,id) and State.record(ui.profile,id).rank==1 and click("返回人物背包"),"actual paid +1 original jewelry material"):finish();return
	var q=open_smith();var mark=State.record(ui.profile,id).duplicate(true)
	if not ck(mend(q,id,graded) and same_marker(State.record(disk().profile,graded),mark) and Gear.worn(ui.profile,"wrist")==graded and click("返回人物背包"),"true quality stone keeps own item UID/hole/record"):finish();return
	var before=model(ui.profile).units.hero1.duplicate(true);var f=open_forge();var cash=int(ui.profile.gold)
	if not ck(f!=null and f.system.advanced_routes.size()==1720 and f.diagnostics.Equip_UpgradeBG.loaded and select_id(f,graded) and f.upgrade.disabled and not f.buy_stone.disabled,"original high jewelry upgrade panel with true stone restriction"):finish();return
	for i in range(4):
		var raw=graded if i==0 else next
		var dest=str(int(raw)+10)
		if not ck(select_id(f,raw) and f.upgrade.disabled and not f.buy_stone.disabled,"actual next edge requires real bought stone "+dest):finish();return
		f.buy_stone.pressed.emit();f.confirm.pressed.emit();f.upgrade.pressed.emit();f.confirm.pressed.emit()
		if not ck(f.latest==dest and Gear.worn(ui.profile,"wrist")==dest and same_marker(State.record(disk().profile,dest),mark) and f.system.stone_stock(ui.profile)==0,"actual paid same-grade high step "+dest):finish();return
		next=dest
	if not ck(next=="121071" and f.system.target(next)=="121081" and int(ui.profile.gold)==cash-480 and disk().profile.inventory[id]==1 and click("返回人物背包") and select_bag(next) and bag().detail.text.contains("追加+1") and bag().detail.text.contains("法力上限 +500"),"Lv125 original wrist checkpoint, four stone cost, untouched ordinary spare"):finish();return
	if not ck(click("返回探索") and await reload_host() and Gear.worn(ui.profile,"wrist")==next and click("进入斗法"),"cold complete actual tiered jewelry in battle"):finish();return
	var cold=ui.sim.units.hero1.duplicate(true);var plain=no_gems(next).units.hero1
	if not ck(cold.atk>before.atk and cold.max_mp==plain.max_mp+500 and cold.get("socket_experience_proof",{}).get("raw_percent")==10 and State.record(ui.profile,next).uid==mark.uid and State.record(ui.profile,"133081").uid==1,"real stronger attack, two isolated items, XP and MP owners"):finish();return
	var level0=int(ui.profile.level);var xp0=int(ui.profile.xp);var base=int(ui.book.values.reward_xp)
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==4,"actual high owner ordinary battle victory"):finish();return
	var earned=(int(ui.profile.level)-level0)*int(ui.book.values.level_xp)+int(ui.profile.xp)-xp0
	ck(earned==base+floori(base*.10) and State.wear_lost(ui.profile,next)==10 and State.wear_lost(ui.profile,"133081")==30,"original XP10% contributes to actual owner reward and both independent wear effects")
	measures={"continued_fixture":true,"start_level":131,"wins":ui.profile.wins,"source":graded,"dest":next,"actual_stones":4,"forge_cost":480,"attack_before":before.atk,"attack_after":cold.atk,"xp_earned":earned,"base_xp":base,"uid":mark.uid,"armor_uid":State.record(ui.profile,"133081").uid,"spare":disk().profile.inventory[id]}
	finish()
