extends "res://tests/equipment_convert_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("EARNED_MANA_EAR ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-ear-exchange-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated earned save, never player source"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var src="150024";var dst="151024";var white="150020"
	var resume="--resume-paid-ear" in OS.get_cmdline_user_args()
	var bought="--resume-white" in OS.get_cmdline_user_args()
	if not ck(p.wins==13 and SchoolWeapon.hand(p)=="431121" and ((p.gold==18530 and p.inventory.get(white)==1 and not p.inventory.has(src) and Gear.worn(p,"ear")=="") if bought else (p.gold==18927 if not resume else Gear.worn(p,"ear")==src)),"actual 13 wins and real main hand, no artificial funds"):finish();return
	if not ck(await start_host() and open_bag(),"cold real host and local original sources"):finish();return
	var pg=convert_open()
	if not ck(pg!=null and pg.art.diagnostics.Equip_ExchangeBG.loaded and pg.system.source.current(true),"real native exchange window and original source"):finish();return
	var sys=pg.system;var live=0
	for id in sys.source.rows:
		if sys.live_pair(id)!="":live+=1
	print("M59_SOURCE ",JSON.stringify({"live":live,"type":sys.book.quality_source.converted.keys(),"add":sys.book.addition_source.converted_rows.keys(),"wear":sys.book.wear_source.converted_items.keys(),"socket":sys.book.socket_source.converted_items.keys()}))
	if not ck(sys.live_pair(src)==dst and sys.live_pair(dst)==src and sys.deep_items(src,dst) and sys.source.rows.size()==180 and live>=66,"new two sourced reciprocal ear edges, old64 and remainder not spuriously live"):finish();return
	var b=sys.book
	if not ck(b.catalog.items[dst].quality_rank==4 and b.catalog.items[dst].szName=="天霜耳坠" and b.quality_source.target(dst)=="" and not b.catalog.items.has("151020") and not b.addition_source.has("151020") and b.addition_source.row(dst).bonus["9"]==[0,33,0,0,59,0] and str(b.catalog.items[dst].unAttrPercentAdd_1)=="39" and str(b.catalog.items[dst].unAttrValueAdd_1)=="59","true native base and +9 MP; source-only white cannot be sold or worn"):finish();return
	if not ck(click("返回人物背包"),"return to real merchant and equipment"):finish();return
	if not resume:
		if not bought:
			if not ck(click("饰品铺 · 单机试营业"),"actual ordinary jewelry seller"):finish();return
			var shop=merchant()
			if not ck(shop!=null and shop.system.ids.size()==17 and not shop.system.ids.has(dst) and not shop.system.ids.has("151020") and int(shop.system.items[white].uPrice)==992 and shop.system.price(white)==397 and buy_id(shop,white) and int(ui.profile.gold)==18530,"buy white life ear: original value992, configured local shop397; no invented alternate shelf"):finish();return
			shop.back.pressed.emit()
		else:
			if not ck(int(ui.profile.gold)==18530 and ui.profile.inventory.get(white)==1,"resume the already-purchased real white earring, do not repurchase or reseed"):finish();return
		if not ck(select_bag(white) and not bag().wear.disabled,"select real ear"):finish();return
		bag().wear.pressed.emit();var quality=open_smith()
		for rank in 4:
			if not ck(mend(quality,str(int(white)+rank),str(int(white)+rank+1)),"actual earned white-stone quality step "+str(rank+1)):finish();return
		if not ck(Gear.worn(ui.profile,"ear")==src and click("返回人物背包"),"real grade4 HP item worn, not a generated fixture"):finish();return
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
	if not ck(pg!=null and marked.rank==9 and marked.socket.holes==1 and marked.socket.gem==State.MANA_GEM and pick_convert(pg,src) and action(pg,pg.buy_btn),"ear with original +9 and imported socket; buy authenticated conversion stone"):finish();return
	if not ck(action(pg,pg.convert_btn) and Gear.worn(disk().profile,"ear")==dst and same_native(State.record(disk().profile,dst),marked) and not disk().profile.inventory.has(src) and not disk().profile.inventory.has(ConvertSrc.MATERIAL) and int(disk().profile.gold)==money-54,"same actual worn UID and inlaid gem/points, only one original stone used"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold load into actual gameplay"):finish();return
	var hero=ui.sim.units.hero1;var base=model(before).units.hero1;var check=model(ui.profile).units.hero1
	print("M59_BATTLE ",JSON.stringify({"now":[hero.max_hp,hero.max_mp],"before":[base.max_hp,base.max_mp],"calc":[check.max_hp,check.max_mp]}))
	if not ck(hero.max_hp==check.max_hp and hero.max_mp==check.max_mp and hero.max_hp<base.max_hp and hero.max_mp>base.max_mp,"real cold combat: native life actually becomes mana without losing gem"):finish();return
	var numbers=[base.max_hp,base.max_mp,hero.max_hp,hero.max_mp]
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==14 and open_bag(),"genuine next fight won"):finish();return
	pg=convert_open();var inv=State.record(ui.profile,dst).duplicate(true)
	if not ck(pg!=null and pick_convert(pg,dst) and action(pg,pg.buy_btn) and action(pg,pg.convert_btn) and Gear.worn(disk().profile,"ear")==src and same_native(inv,State.record(disk().profile,src)) and not disk().profile.inventory.has(dst),"reverse conversion; same real UID and fully preserved ear after combat"):finish();return
	measures={"original_edges":180,"active_edges":live,"conversion_only":dst,"wearer":marked.uid,"gem":marked.socket.gem,"rank":marked.rank,"wins":ui.profile.wins,"before_hp_mp":numbers.slice(0,2),"after_hp_mp":numbers.slice(2),"wallet":ui.profile.gold}
	finish()
