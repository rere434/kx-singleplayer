extends "res://tests/personal_item_depot_host.gd"
const Iron=preload("res://game/iron_weapon.gd")
const Pay=preload("res://game/iron_custody_orders.gd")
func run():
	var argv=OS.get_cmdline_user_args();if argv.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=argv[0];var real_root=argv[1];var id=Iron.ID
	p=Disk.unpack_slot(Disk.read_json(S).value).profile;rev=FileAccess.get_sha256(S);var initial=p.duplicate(true)
	var old=Disk.unpack_slot(Disk.read_json("user://historic-iron.json").value).profile;var oldsum=FileAccess.get_sha256("user://historic-iron.json")
	if not ck(p.wins==5 and p.gold==9666 and not p.inventory.has(id) and not p.has(Pay.KEY) and old.wins==1 and old.gold==41 and old.inventory.get(id)==1 and old.get(Iron.KEY,"")=="" and not old.has(Pay.KEY) and not old.has(Iron.RECEIPTS),"two actual historic Shushan original-shape slots, unpurchased new buyer and real past buyer paid 31 without stored ticket"):done();return
	var shop=Iron.new()
	if not ck(shop.load_source(real_root,Iron.candidate_look(p),id) and shop.record.price==31 and shop.record.verified and shop.check(p,"buy").ok,"real iron merchant, original 31 silver and candidate identity, new purchase eligible"):done();return
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"centercity03") and w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"original city counter, test ground only"):done();return
	w.source_quest_requested.connect(entered);for i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"F opens regular item warehouse"):done();return
	for i in 1000:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	var sys=pop.system;var uid=int(Add.inspect(p).next)
	if not ck(pop.live() and sys.names.size()==113 and sys.names[id]=="铁剑" and sys.max_wear[id]>0 and not sys.options(p).has(id),"full source includes all seven Shushan shop rows, but purchase state gates each"):done();return
	if not ck(Iron.available_item(old,id) and shop.check(old,"wear").ok and not sys.options(old).has(id) and not sys.prepare(old,"deposit",id,1).ok and oldsum==FileAccess.get_sha256("user://historic-iron.json"),"old legitimate iron still usable, no retroactive acquisition UID or store admission, original bytes unchanged"):done();return
	if not ck(shop.quote(p,"buy").ok and not shop.commit(p,func(_c):return {"ok":false}).ok and p==initial and saves==0 and FileAccess.get_sha256(S)==rev,"cancelled write creates neither paid ticket nor item and charges no silver"):done();return
	if not ck(shop.quote(p,"buy").ok and shop.commit(p,persist).ok and p.gold==9635 and p.inventory[id]==1 and Pay.verify(p,uid) and Add.record(p,id).uid==uid and p[Pay.KEY].paid[str(uid)]==31 and p[Iron.RECEIPTS][id]==1 and not p.has(Iron.KEY),"real payment 9666->9635, physical UID plus original receipt saved in same write; no auto-equip"):done();return
	var afterpaid=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(Pay.verify(afterpaid,uid) and Add.record(afterpaid,id).uid==uid and shop.check(afterpaid,"wear").ok and not shop.check(afterpaid,"buy").ok,"cold new purchase, wearable while in bag, never a free replacement"):done();return
	pop.choose(id);pop.cell_clicked(1);pop.approve.pressed.emit();var mid=Disk.unpack_slot(Disk.read_json(S).value).profile;var housed=Dep.state(mid)
	if not ck(saves==2 and not housed.is_empty() and not mid.inventory.has(id) and housed.slots["2"].mark.uid==uid and mid[Pay.KEY]==afterpaid[Pay.KEY] and mid[Iron.RECEIPTS]==afterpaid[Iron.RECEIPTS] and not Iron.available_item(mid,id),"actual same UID in slot2, physical bag clear, source ownership retained, cannot count as hand weapon"):done();return
	var buy=shop.check(mid,"buy")
	if not ck(not buy.ok and str(buy.message).contains("个人物仓") and not shop.check(mid,"wear").ok,"original shop directly sees reserved unique sword; no rebuy and no equip from storage"):done();return
	var wrong=mid.duplicate(true);wrong[Pay.KEY].paid.erase(str(uid));ck(Dep.state(wrong).is_empty(),"missing real paid UID record quarantined")
	var fake=mid.duplicate(true);fake[Dep.KEY].slots["2"].mark.uid=uid+1;fake[Add.KEY].next=uid+2;ck(Dep.state(fake).is_empty(),"cannot swap an old or fabricated same-model sword into a paid entity")
	pop.cell_clicked(1);pop.approve.pressed.emit()
	var final=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(saves==3 and Dep.state(final).slots.is_empty() and final.inventory==afterpaid.inventory and final.gold==9635 and final.wins==5 and Add.record(final,id).uid==uid and Pay.verify(final,uid) and shop.check(final,"wear").ok and not shop.check(final,"buy").ok and oldsum==FileAccess.get_sha256("user://historic-iron.json"),"paid item back, same individual and only 31 spent, both cold saves correctly distinct"):done();return
	print("ACTUAL_PAID_IRON ",JSON.stringify({"uid":uid,"gold_before":9666,"gold_after":final.gold,"original_price":31,"historical_iron_usable_not_depositable":true,"wins":final.wins,"writes":saves}));done()
