extends "res://tests/equipment_convert_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("EARNED_NATIVE_RING ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-native-ring-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated earned save, never player source"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var src="140034";var dst="141034";var white="140030"
	var resume="--resume-paid-ring" in OS.get_cmdline_user_args();var primary=Gear.worn(p,"ear");var other=State.record(p,primary).duplicate(true)
	if not ck(int(p.wins)==14 and SchoolWeapon.hand(p)=="431121" and primary=="150024" and other.uid==4 and other.rank==9 and other.socket.gem==State.MANA_GEM and (p.gold==14704 if not resume else Gear.worn(p,"ring")==src),"real 14 victories with the previously exchanged ear intact and no added funds"):finish();return
	if not ck(await start_host() and open_bag(),"cold real host and local original sources"):finish();return
	var pg=convert_open()
	if not ck(pg!=null and pg.art.diagnostics.Equip_ExchangeBG.loaded and pg.system.source.current(true),"real native exchange window and original source"):finish();return
	var sys=pg.system;var live=0
	for id in sys.source.rows:
		if sys.live_pair(id)!="":live+=1
	print("M60_SOURCE ",JSON.stringify({"live":live,"type":sys.book.quality_source.converted.keys(),"add":sys.book.addition_source.converted_rows.keys(),"wear":sys.book.wear_source.converted_items.keys(),"socket":sys.book.socket_source.converted_items.keys()}))
	if not ck(sys.live_pair(src)==dst and sys.live_pair(dst)==src and sys.deep_items(src,dst) and sys.source.rows.size()==180 and live>=68,"two new true ring edges; all 66 previous play routes remain live"):finish();return
	var b=sys.book
	if not ck(b.catalog.items[dst].quality_rank==4 and b.catalog.items[dst].szName=="金龙戒指" and b.catalog.items[dst].paired_secondary=="spd" and b.quality_source.target(dst)=="" and not b.catalog.items.has("141030") and not b.addition_source.has("141030") and b.addition_source.row(dst).bonus["9"]==[30,40] and int(b.catalog.items[dst].unAttrPercentAdd_4)==38 and int(b.catalog.items[dst].unAttrValueAdd_7)==40 and int(b.catalog.items[dst].unAttrPercentAdd_1)==0 and int(b.catalog.items[dst].unAttrValueAdd_1)==0 and Gear.statline(b.catalog.items[dst]).contains("敏捷"),"source only: grade4 original speed columns plus real +9 progression; no invented MP"):finish();return
	if not ck(click("返回人物背包"),"return to real merchant and equipment"):finish();return
	if not resume:
		if not ck(click("饰品铺 · 单机试营业"),"actual original shelf not a fabricated gold-ring merchant"):finish();return
		var shop=merchant();var money_before=int(ui.profile.gold)
		if not ck(shop!=null and shop.system.ids.size()==17 and not shop.system.ids.has(dst) and not shop.system.ids.has("141030") and int(shop.system.items[white].uPrice)==1447 and shop.system.price(white)==579 and buy_id(shop,white) and int(ui.profile.gold)==money_before-579,"actual shop sale: white attack ring raw1447 vs configured local579"):finish();return
		shop.back.pressed.emit()
		if not ck(select_bag(white) and not bag().wear.disabled,"select real attack ring"):finish();return
		bag().wear.pressed.emit();var quality=open_smith()
		for rank in 4:
			if not ck(mend(quality,str(int(white)+rank),str(int(white)+rank+1)),"actual earned white-stone quality step "+str(rank+1)):finish();return
		if not ck(Gear.worn(ui.profile,"ring")==src and click("返回人物背包"),"real grade4 attack item worn, not a generated fixture"):finish();return
	var sock=open_socket()
	if State.record(ui.profile,src).get("socket",{}).get("holes",0)==0:
		if not ck(sock!=null and choose(sock,src) and perform(sock,sock.drill_button) and perform(sock,sock.open_button),"actual original +one hole"):finish();return
	if State.record(ui.profile,src).get("socket",{}).get("gem","")=="":
		if not ck(choose(sock,src) and perform(sock,sock.gem_button) and perform(sock,sock.inlay_button),"buy and inlay native mana gem"):finish();return
	if not ck(click("返回人物背包"),"return from socket"):finish();return
	var ap=open_add()
	if int(State.record(ui.profile,src).rank)<9:
		if not ck(ap!=null and Ordinary.config().tier_prices["9"]==3500 and stone(ap,src,9),"authentic +9 packet at standard unaltered 3500-silver cost"):finish();return
	if not ck(click("返回人物背包"),"return to exchange"):finish();return
	pg=convert_open();var marked=State.record(ui.profile,src).duplicate(true);var before=ui.profile.duplicate(true);var money=int(before.gold)
	if not ck(pg!=null and marked.rank==9 and marked.socket.holes==1 and marked.socket.gem==State.MANA_GEM and pick_convert(pg,src) and action(pg,pg.buy_btn),"ring with original +9 and imported socket; buy authenticated conversion stone"):finish();return
	if not ck(action(pg,pg.convert_btn) and Gear.worn(disk().profile,"ring")==dst and same_native(State.record(disk().profile,dst),marked) and not disk().profile.inventory.has(src) and not disk().profile.inventory.has(ConvertSrc.MATERIAL) and int(disk().profile.gold)==money-54,"same actual worn UID and inlaid gem/points, only one original stone used"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold load into actual gameplay"):finish();return
	var hero=ui.sim.units.hero1;var base=model(before).units.hero1;var check=model(ui.profile).units.hero1
	print("M60_BATTLE ",JSON.stringify({"now":[hero.atk,hero.spd,hero.max_mp],"before":[base.atk,base.spd,base.max_mp],"calc":[check.atk,check.spd,check.max_mp]}))
	if not ck(hero.atk==check.atk and hero.spd==check.spd and hero.max_mp==check.max_mp and hero.atk<base.atk and hero.spd>base.spd and hero.max_mp==base.max_mp and hero.max_hp==base.max_hp and Gear.speed_parts(ui.profile,ui.book.catalog.items)==[68,80] and Gear.worn(ui.profile,"ear")==primary and same_native(State.record(ui.profile,primary),other),"cold 5670 ring actually changes attack into speed; zero MP gain, same hero/ear and both gems"):finish();return
	var numbers=[base.atk,base.spd,base.max_mp,hero.atk,hero.spd,hero.max_mp]
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==15 and open_bag(),"genuine next fight won after initiative change"):finish();return
	pg=convert_open();var inv=State.record(ui.profile,dst).duplicate(true)
	if not ck(pg!=null and pick_convert(pg,dst) and action(pg,pg.buy_btn) and action(pg,pg.convert_btn) and Gear.worn(disk().profile,"ring")==src and same_native(inv,State.record(disk().profile,src)) and not disk().profile.inventory.has(dst),"reverse conversion; same real UID and fully preserved ring after combat"):finish();return
	measures={"original_edges":180,"active_edges":live,"conversion_only":dst,"wearer":marked.uid,"gem":marked.socket.gem,"rank":marked.rank,"wins":ui.profile.wins,"before_atk_spd_mp":numbers.slice(0,3),"after_atk_spd_mp":numbers.slice(3),"wallet":ui.profile.gold}
	finish()
