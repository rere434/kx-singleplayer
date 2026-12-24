extends "res://tests/personal_item_depot_host.gd"
const WPN=preload("res://game/school_weapon.gd")
func run():
	var argv=OS.get_cmdline_user_args();if argv.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=argv[0];var real_root=argv[1]
	p=Disk.unpack_slot(Disk.read_json(S).value).profile;rev=FileAccess.get_sha256(S);var initial=p.duplicate(true)
	var id="431000";var current="431124";var number=int(Add.inspect(p).next)
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(p.wins==28 and p.gold==725 and WPN.issued(p,id) and WPN.available(p,id) and WPN.hand(p)==current and w.setup(base,"centercity03"),"existing 28-win 725 silver role; previously bought original wheel, separate true equipped upgraded wheel"):done();return
	if not ck(w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"original 914 counter on explicit logical domain, test terrain"):done();return
	w.source_quest_requested.connect(entered);for i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"real F contact opens required counter"):done();return
	for i in 1000:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	var svc=WPN.new();var sys=pop.system;var site=pop.live
	if not ck(pop.live() and sys.names.size()==113 and sys.weapon_files.size()==2 and sys.names[id]=="兽骨飞斩" and sys.max_wear[id]==800 and sys.names.has("420000") and not sys.options(p).has("420000"),"49 other-school white rows plus seven Shushan shelf IDs, no cross-school iron grant"):done();return
	if not ck(svc.load_catalog(real_root,p) and svc.check_for(p,id,"wear").ok and not svc.check_for(p,id,"buy").ok and sys.options(p).has(id),"actual attainable weapon accepted by real merchant/equip handler as already paid and wearable"):done();return
	ck(not sys.prepare(p,"deposit",current,3).ok and not sys.prepare(p,"deposit","420000",3).ok and not sys.prepare(p,"deposit","570000",3).ok,"currently worn/socketed/top grade, unreceipted iron and other school remain protected")
	var bad=p.duplicate(true);bad[WPN.RECEIPTS].erase(id);ck(not sys.prepare(bad,"deposit",id,3).ok,"bag row without genuine holder/school receipt not transferable")
	bad=p.duplicate(true);bad.inventory[id]=2;ck(not sys.prepare(bad,"deposit",id,3).ok,"ambiguous duplicated weapon cannot enter")
	bad=p.duplicate(true);bad[WPN.KEY]=id;ck(not sys.prepare(bad,"deposit",id,3).ok,"worn actual original base weapon cannot enter")
	pop.choose(id);pop.cell_clicked(2);pop.approve.pressed.emit()
	var mid=Disk.unpack_slot(Disk.read_json(S).value).profile;var bank=Dep.state(mid)
	if not ck(saves==1 and not bank.is_empty() and bank.slots["3"].id==id and int(bank.slots["3"].mark.uid)==number and not mid.inventory.has(id) and WPN.issued(mid,id) and not WPN.available(mid,id) and WPN.hand(mid)==current and mid[WPN.RECEIPTS]==initial[WPN.RECEIPTS],"cold custody: exact issued receipt retained with dealer, physical bag count goes to zero, right hand unchanged"):done();return
	var buy=svc.check_for(mid,id,"buy");var wear=svc.check_for(mid,id,"wear")
	if not ck(not buy.ok and str(buy.message).contains("每种武器仅可合法购一把") and not wear.ok and not WPN.mode(mid,svc.facts_for(id)),"same weapon cannot be repurchased, worn or supply attack from depot, real consumer checks"):done();return
	var receipt_lost=mid.duplicate(true);receipt_lost[WPN.RECEIPTS].erase(id);ck(Dep.state(receipt_lost).is_empty(),"lost receipt quarantines housed weapon rather than granting a new receipt")
	var overlap=mid.duplicate(true);overlap.inventory[id]=1;ck(not sys.prepare(overlap,"withdraw",id,3).ok,"conflicting same-ID weapon cannot overwrite or become a second weapon")
	pop.cell_clicked(2);pop.approve.pressed.emit()
	var fin=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(saves==2 and Dep.state(fin).slots.is_empty() and fin.inventory==initial.inventory and fin[WPN.RECEIPTS]==initial[WPN.RECEIPTS] and WPN.hand(fin)==current and Add.record(fin,id).uid==number and fin.gold==725 and fin.wins==28 and svc.check_for(fin,id,"wear").ok and not svc.check_for(fin,id,"buy").ok,"true independent cold UID back; same quantities, purchase history, original equipped wheel, money, win and actual eligibility"):done();return
	var q=sys.quote(p,"deposit",id,3,site);var file=FileAccess.open(base.path_join("ini/WeaponSkillName.ini"),FileAccess.READ_WRITE);file.seek_end();file.store_string("\n;fixture only");file.close()
	ck(q.ok and not sys.commit(p,q.token,site,persist).ok and saves==2,"changed source weapon-class table cancels pending custody")
	print("ACTUAL_DEPOT_WEAPON ", JSON.stringify({"original_id":id,"uid":number,"equipped_before_after":current,"cold_receipt":fin[WPN.RECEIPTS][id],"all_original_shop_rows":49,"writes":saves}));done()
