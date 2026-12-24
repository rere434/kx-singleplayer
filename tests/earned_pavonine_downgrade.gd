extends "res://tests/equipment_convert_host.gd"
const Down=preload("res://game/equipment_downgrade.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EARNED_PAVONINE ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func open_repair():
	if not click("装备修理 · 耐久"):return null
	return ui.body.find_child("RepairSmith",true,false)
func shop_page():
	if not click("装备降级 · 童小灵"):return null
	return ui.body.find_child("EquipmentDowngrade",true,false)
func select_real(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.item_list.select(i+1);pg.item_list.item_selected.emit(i+1);return pg.chosen==id
func press_real(pg,b:Button)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return pg.last.get("ok",false)
func true_wallet_fight()->bool:
	if not click("返回人物背包") or not click("返回探索"):return false
	# Test-only drop acceleration, no profile/stock/price edit. Real settlement
	# must credit all 380 under the existing ordinary victory receipt.
	var path=Down.Wallet.LOCAL
	if FileAccess.file_exists(path):return false
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify({"award":380,"chance_pct":100,"daily_cap":1000}));f.close()
	var result=await duel()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return result and Down.Wallet.config().award==12 and Down.Wallet.config().chance_pct==35
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-pavonine-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated prior earned save, no writes to player's data"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var src="140044";var dest="140034";var p=disk().profile;var owned=State.record(p,src);var pair=State.record(p,"150044")
	var resume="--resume-after-win" in OS.get_cmdline_user_args();var current=Down.Wallet.ledger(p)
	if not ck((p.wins==17 if resume else p.wins==16 and p.gold==9474) and owned.uid==5 and owned.rank==9 and owned.socket.gem==State.MANA_GEM and pair.uid==4 and (current.balance>=380 if resume else current.balance<380),"true earned post-M61 inventory, 2 independent UID and original equipped tier"):finish();return
	if not ck(await start_host() and open_bag(),"actual character and equipment entry"):finish();return
	var pg=shop_page()
	if not ck(pg!=null and pg.system.src.layout.size()==15 and pg.system.src.gift_facts.arena==380 and pg.system.src.price==380 and pg.system.routes.get(src)==dest and pg.system.routes.get("140030","")=="" and pg.system.routes.size()>500 and pg.system.forge.goods[src].level==72 and pg.system.forge.goods[dest].level==52,"matched actual two original UI layouts, distinct 380 currencies, unique 72→52 predecessor"):finish();return
	if not resume:
		if not ck(pg.buy.disabled and pg.system.quote_data(p,"buy","").code=="funds" and select_real(pg,src) and pg.use.disabled and pg.system.quote_data(p,"lower",src).code=="wear","cannot buy at low earned balance; independent original full-durability gate"):finish();return
		var old_balance=int(current.balance)
		if not ck(await true_wallet_fight() and ui.profile.wins==17 and Down.Wallet.ledger(ui.profile).balance==old_balance+380 and open_bag(),"genuine extra ordinary victory via engine with isolated accelerated drop; production reward policy restored"):finish();return
		pg=shop_page()
	if not ck(pg!=null and pg.system.stock(ui.profile)==0 and not pg.buy.disabled,"real earned wallet sufficient at unchanged production 380 price"):finish();return
	var balance=int(Down.Wallet.ledger(ui.profile).balance);var money=int(ui.profile.gold)
	if not ck(press_real(pg,pg.buy) and pg.system.stock(disk().profile)==1 and Down.Wallet.ledger(ui.profile).balance==balance-380 and int(ui.profile.gold)==money and not ui.profile.inventory.has(Down.Source.GIFT),"true original naked stone purchase debits exactly 380 previously earned spirit; zero silver or arena fees"):finish();return
	if not ck(select_real(pg,src) and pg.use.disabled and click("返回人物背包"),"worn item still locked until actual repair"):finish();return
	var rep=open_repair()
	if not ck(rep!=null and choose(rep,src) and perform(rep,rep.normal_button) and State.wear_lost(disk().profile,src)==0 and click("返回人物背包"),"real paid normal repair before lowering, same UID"):finish();return
	if not ck(symbols([Bond.BIND]),"real shop bought original eternal symbol for one silver"):finish();return
	var bd=right_symbol(Bond.BIND)
	if not ck(bd!=null and pick_bind(bd,src) and use_binding(bd,"bind") and State.protected_id(ui.profile,src) and click("返回人物背包"),"real source ring physically bound before the tested transition"):finish();return
	pg=shop_page();var before=ui.profile.duplicate(true);var marker=State.record(before,src).duplicate(true)
	if not ck(pg!=null and select_real(pg,src) and not pg.use.disabled and pg.system.quote_data(ui.profile,"lower",src,true).ok,"real grade4 full wear +9 actual gem & binding all clear"):finish();return
	var skins={"main":pg.art.diagnostics.get("Equip_Equipdegrade1BG",{}).get("loaded",false),"shop":pg.art.diagnostics.get("Equip_Equipdegrade2BG",{}).get("loaded",false)}
	var data=FileAccess.get_file_as_bytes(SLOT);pg.use.pressed.emit();pg.cancel.pressed.emit()
	if not ck(data==FileAccess.get_file_as_bytes(SLOT) and pg.system.stock(ui.profile)==1,"cancel keeps physical stone and source unchanged"):finish();return
	var original=pg.persist_profile;pg.persist_profile=func(_c):return {"ok":false}
	pg.use.pressed.emit();pg.confirm.pressed.emit();pg.persist_profile=original
	if not ck(not pg.last.ok and pg.last.code=="disk" and data==FileAccess.get_file_as_bytes(SLOT) and pg.system.stock(ui.profile)==1,"simulated write failure does not charge stone, detach gear or change files"):finish();return
	if not ck(press_real(pg,pg.use) and pg.system.stock(disk().profile)==0 and disk().profile.level==before.level and Gear.worn(ui.profile,"ring")==dest and same_native(marker,State.record(disk().profile,dest)) and State.protected_id(ui.profile,dest) and not ui.profile.inventory.has(src) and same_native(State.record(before,"150044"),State.record(disk().profile,"150044")),"guaranteed one grade-preserving level step, same bound UID/gem/+9, no cash refund or player level loss"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold reload actual lowered equipment enters real battle"):finish();return
	var h1=ui.sim.units.hero1;var old=model(before).units.hero1
	print("PAVONINE_BATTLE ",JSON.stringify({"old_atk":old.atk,"new_atk":h1.atk,"mp":h1.max_mp,"old_mp":old.max_mp}))
	if not ck(h1.atk<old.atk and h1.atk==model(ui.profile).units.hero1.atk and h1.max_mp==old.max_mp and ui.profile.level==before.level and State.record(ui.profile,dest).binding.release_at==0,"native downgraded ring really lowers attack and retains actual mana gem/protection"):finish();return
	var after=int(h1.atk)
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==18 and State.protected_id(disk().profile,dest),"18th ordinary victory after downgrade with actual binding"):finish();return
	measures={"source":src,"dest":dest,"old_item_level":72,"new_item_level":52,"character_level_at_transaction":before.level,"same_uid":int(marker.uid),"rank":marker.rank,"gem":marker.socket.gem,"paid_spirit":380,"before_atk":old.atk,"after_atk":after,"wins":ui.profile.wins,"skins_loaded":skins}
	finish()
