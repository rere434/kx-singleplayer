extends "res://tests/native_gems_host.gd"
const Repairer=preload("res://game/durability_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("ARMOR_COMPLETE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func pace(n:int):
	var f=FileAccess.open(Repairer.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"wear_per_victory_raw":n}));f.close()
func buy_robe(shop,id:String)->bool:
	shop.shelf_buttons[0].pressed.emit()
	if shop.chosen!=id or shop.buy.disabled:return false
	shop.buy.pressed.emit();shop.confirm.pressed.emit()
	return shop.last_bought==id
func bare_both()->Dictionary:
	var p=ui.profile.duplicate(true);p.armor_worn_v1.erase("robe");p.armor_worn_v1.erase("boots");return model(p).units.hero1
func wear_gems_only()->Dictionary:
	var p=ui.profile.duplicate(true)
	for slot in ["robe","boots"]:
		var id=p.armor_worn_v1[slot];p[State.KEY].pieces[id].erase("socket")
	return model(p).units.hero1
func buy_inlay(pg,id,gem:String,hole:int=1)->bool:
	if not choose(pg,id) or not set_gem(pg,gem):return false
	if hole==2:pg.second_slot.pressed.emit()
	return perform(pg,pg.gem_button) and perform(pg,pg.inlay_button)
func normal_repair(pg,id:String)->bool:return choose(pg,id) and perform(pg,pg.normal_button)
func special_repair(pg,id:String)->bool:return choose(pg,id) and not pg.special_button.disabled and perform(pg,pg.special_button)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-armor-complete-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh formal player, empty file"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and await duel() and open_bag() and click("服装商 · 门派衣服"),"actual first ordinary victory then own-school clothes merchant"):finish();return
	var s=merchant();var robe=str(130+int(ui.profile.created_role.school_id))+"000";var robe2=str(int(robe)+10);var shoe="181000";var shoe2="181010"
	if not ck(s!=null and s.system.ids.size()==24 and buy_robe(s,robe) and buy_robe(s,robe) and int(disk().profile.gold)==10,"two true school robes 31 silver each, one ordinary spare"):finish();return
	s.back.pressed.emit()
	if not ck(select_bag(robe) and bag().detail.text.contains("45.0/45.0") and not bag().wear.disabled,"original robe max durability and unmarked wear"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await duel() and State.wear_lost(disk().profile,robe)==10 and open_bag() and click("防具商 · 鞋与腰带"),"real robe wear on second victory; ordinary armor shop"):finish();return
	s=merchant()
	if not ck(buy_id(s,shoe) and int(disk().profile.gold)==51,"real native defense shoes acquired, original silver"):finish();return
	s.back.pressed.emit()
	if not ck(select_bag(shoe) and not bag().wear.disabled and bag().detail.text.contains("45.0/45.0"),"source shoes initial cap"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await duel() and open_bag(),"third natural victory produces independent shoe wear"):finish();return
	var robe_uid=int(State.record(ui.profile,robe).uid);var shoe_uid=int(State.record(ui.profile,shoe).uid);var pg=open_socket()
	if not ck(pg!=null and robe_uid!=shoe_uid and pg.system.facts.robe_items.size()==24 and pg.system.facts.boots_items.size()==8 and pg.system.facts.belt_items.size()==8,"32 additional source items and old belt family; distinct worn UIDs"):finish();return
	if not ck(choose(pg,robe) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and buy_inlay(pg,robe,"8001013") and State.record(disk().profile,robe).socket.gem=="8001013","true +500 life on worn robe, material consumed"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"fourth normal reward supports shoe stone"):finish();return
	pg=open_socket()
	if not ck(choose(pg,shoe) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and set_gem(pg,"8001013") and pg.inlay_button.disabled and buy_inlay(pg,shoe,"8001016"),"shoe truly can open; official life restricted; +50 sensitivity accepted"):finish();return
	if not ck(click("返回人物背包") and select_bag(shoe) and bag().detail.text.contains("敏捷 +50") and click("返回探索") and click("进入斗法"),"real worn bag detail and normal fight"):finish();return
	var plain=wear_gems_only()
	if not ck(ui.sim.units.hero1.max_hp==plain.max_hp+500 and ui.sim.units.hero1.spd==plain.spd+50 and ui.sim.units.hero1.def>bare_both().def and await auto_win() and click("返回地图"),"actual combined original base stats and gems; correct separate effects"):finish();return
	while int(ui.profile.level)<20 and int(ui.profile.wins)<22:
		if not await duel():ck(false,"natural ordinary victory until Lv20");finish();return
	if not ck(int(ui.profile.level)>=20 and open_bag(),"natural Lv20 without editing level or rewards"):finish();return
	pg=open_socket()
	if not ck(choose(pg,robe) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and buy_inlay(pg,robe,"8001020",2) and choose(pg,shoe) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and buy_inlay(pg,shoe,"8001019",2),"actual two independent holes on each piece, robe mana400 and boot mana250"):finish();return
	if not ck(click("返回人物背包") and select_bag(robe) and bag().detail.text.contains("法力上限 +400") and bag().detail.text.contains("生命上限 +500"),"real bag original visual notice and both robe sockets"):finish();return
	var f=open_forge()
	if not ck(f!=null and f.system.robe_routes.size()==18 and f.system.target(robe)==robe2 and f.system.target(shoe)==shoe2 and select_id(f,robe) and not f.upgrade.disabled,"18 source robe progression edges and existing six shoe edges"):finish();return
	var wear0=State.wear_lost(ui.profile,robe);var cash=int(ui.profile.gold);var fee=int(f.system.fee(robe));f.upgrade.pressed.emit();f.confirm.pressed.emit()
	if not ck(f.latest==robe2 and int(disk().profile.gold)==cash-fee and State.record(disk().profile,robe2).uid==robe_uid and int(disk().profile.inventory[robe])==1 and State.record(disk().profile,robe).is_empty() and State.wear_lost(disk().profile,robe2)==wear0 and ui.book.armor.worn(ui.profile,"robe")==robe2,"actual natural Lv20 robe upgrade; same UID/spare/hole/loss"):finish();return
	if not ck(select_id(f,shoe) and not f.upgrade.disabled,"real native Lv17 shoe target available"):finish();return
	wear0=State.wear_lost(ui.profile,shoe);cash=int(ui.profile.gold);fee=int(f.system.fee(shoe));f.upgrade.pressed.emit();f.confirm.pressed.emit()
	if not ck(f.latest==shoe2 and int(disk().profile.gold)==cash-fee and State.record(disk().profile,shoe2).uid==shoe_uid and State.wear_lost(disk().profile,shoe2)==wear0 and State.record(ui.profile,robe2).socket.gem2=="8001020" and State.record(ui.profile,shoe2).socket.gem2=="8001019","boots upgrade separate piece, both pairs of gems survive"):finish();return
	if not ck(click("返回人物背包") and click("装备修理 · 耐久"),"real repair entry for both new families"):finish();return
	var rep=ui.body.find_child("RepairSmith",true,false)
	if not ck(rep!=null and normal_repair(rep,robe2) and normal_repair(rep,shoe2) and State.wear_lost(disk().profile,robe2)==0 and State.wear_lost(disk().profile,shoe2)==0,"normal repairs preserve same UIDs"):finish();return
	if not ck(click("返回人物背包") and select_bag(robe2) and not bag().clear_wear.disabled,"upgraded robe still worn"):finish();return
	bag().clear_wear.pressed.emit()
	var without=int(bag().stat_values[0].text)
	if not ck(select_bag(robe) and not bag().wear.disabled,"plain ordinary twin remains selectable"):finish();return
	bag().wear.pressed.emit()
	if not ck(int(bag().stat_values[0].text)==without and select_bag(robe2) and not bag().wear.disabled,"old plain twin does not copy +500"):finish();return
	bag().wear.pressed.emit()
	if not ck(int(bag().stat_values[0].text)==without+500 and click("返回探索") and await reload_host() and click("进入斗法"),"exact marked robe rewear and cold start"):finish();return
	plain=wear_gems_only();var u=ui.sim.units.hero1
	if not ck(u.max_hp==plain.max_hp+500 and u.max_mp==plain.max_mp+650 and u.spd==plain.spd+50 and u.def>bare_both().def,"cold battle reflects all four gem slots and both defense sources"):finish();return
	var cold=[u.max_hp,u.max_mp,u.spd,u.def];pace(600)
	if not ck(await auto_win() and click("返回地图") and State.wear_lost(disk().profile,robe2)==500 and State.wear_lost(disk().profile,shoe2)==500 and click("进入斗法"),"accelerate only durability policy for genuine zero-wear settlement, not levels or money"):finish();return
	u=ui.sim.units.hero1;plain=bare_both();var broken=[u.max_hp,u.max_mp,u.spd,u.def]
	if not ck(broken==[plain.max_hp,plain.max_mp,plain.spd,plain.def] and await auto_win() and click("返回地图") and open_bag() and select_bag(shoe2) and bag().detail.text.contains("失效"),"broken clothes and shoes remove all original and gem stats"):finish();return
	bag().clear_wear.pressed.emit()
	if not ck(bag().wear.disabled and select_bag(robe2) and not bag().clear_wear.disabled,"broken shoes remove, cannot rewear, robe still worn"):finish();return
	bag().clear_wear.pressed.emit()
	if not ck(bag().wear.disabled and click("装备修理 · 耐久"),"broken clothes likewise cannot rewear"):finish();return
	rep=ui.body.find_child("RepairSmith",true,false)
	if not ck(rep!=null and choose(rep,robe2) and rep.normal_button.disabled and special_repair(rep,robe2) and special_repair(rep,shoe2) and State.record(ui.profile,robe2).uid==robe_uid and State.record(ui.profile,shoe2).uid==shoe_uid and not disk().profile.inventory.has(State.GOLD_ORE),"two white items repaired for wages only, preserving their respective physical UIDs"):finish();return
	if not ck(click("返回人物背包") and select_bag(robe2) and not bag().wear.disabled,"repaired robe wearable"):finish();return
	bag().wear.pressed.emit()
	if not ck(select_bag(shoe2) and not bag().wear.disabled,"repaired shoes wearable"):finish();return
	bag().wear.pressed.emit();pace(10)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold repaired and reworn real fight"):finish();return
	u=ui.sim.units.hero1;plain=wear_gems_only()
	ck(u.max_hp==plain.max_hp+500 and u.max_mp==plain.max_mp+650 and u.spd==plain.spd+50 and u.def>bare_both().def,"all four original socket stats restored, no character/companion transfer")
	measures={"robe_uid":robe_uid,"boot_uid":shoe_uid,"robe_id":robe2,"boot_id":shoe2,"cold":cold,"broken":broken,"restored":[u.max_hp,u.max_mp,u.spd,u.def],"wins":ui.profile.wins,"level":ui.profile.level}
	finish()
