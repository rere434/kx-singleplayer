extends "res://tests/golden_purse_guard.gd"
const Bk=preload("res://rules/rule_book.gd")
const G=Mall.Premium
func done():print("PREMIUM_EQUIPMENT_SOURCE ",JSON.stringify({"checks":count,"bad":errors,"disk_role_writes":0}));quit(0 if errors.is_empty() else 1)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-premium-source-"):quit(3);return
	var raw=FileAccess.get_sha256(a[1]);var p=Disk.unpack_slot(Disk.read_json(a[1]).value).profile
	var b=Bk.new();b.setup();b.load_accessories(a[0]);b.load_quality(a[0]);b.armor.load_local(a[0],b.quality_source.armor_grade)
	var model=Mall.new()
	if not ck(model.prepare(a[0],true,b),"load 5670 mall + actual equipped consumers"):done();return
	var live=[];var refusal=[]
	for id in G.IDS:
		var z=model.goods.get(id,{})
		ck(G.shelf(model,id),"exact section 503 and unique 98 listing, original durability: "+id)
		if z.get("route")=="premium_gear":live.append(id)
		else:refusal.append(id)
	print("PREMIUM_ORIGINAL_SHELF ",JSON.stringify({"ready":live,"read_only":refusal}))
	if not ck("110013" in live and "420003" in refusal and "564003" in refusal and live.size()>=6,"real primary accessory; weapons awaiting separate license/equip proof stay locked"):done();return
	var before=p.duplicate(true);var id="110013";var q=model.quote(p,id)
	if not ck(q.ok,"original water charm is affordable/wearable by old earned same role: "+str(q)):done();return
	ck(not model.commit(p,q.token,refuse).ok and p==before,"disk rejection no currency/item/uid loss")
	q=model.quote(p,id);model.cancel();ck(not model.commit(p,q.token,accept).ok and p==before,"canceled confirmation cannot spend")
	q=model.quote(p,id);var sold=model.commit(p,q.token,accept)
	if not ck(sold.ok,"single actual candidate for 98: "+str(sold)):done();return
	var w=Mall.ledger(p);var t=p[G.KEY].orders[0];var mark=G.A.record(p,id)
	ck(w.balance==5 and w.earned==before.local_spirit_shop.earned and p.gold==216 and int(t.uid)==int(mark.uid) and t.ticket==w.purchase.uid,"98 earned spirit, independent exact sameUID & ticket; no silver")
	ck(mark=={"uid":int(t.uid),"rank":0,"points":0,"wear":0} and p.inventory[id]==1 and G.A.wear_cap(b.catalog.items[id])==700,"unworn grade3, full 70 durability, no bonus/holes")
	ck(not G.eligible(p,model,b,id).ok,"same item still in bag, no second physical UID")
	ck(not model.commit(p,q.token,accept).ok,"same token never replays")
	var gr=preload("res://game/progression.gd").new();gr.setup(b)
	var r=gr.equip(p,id)
	ck(r.ok and G.Gear.worn(p,"charm")==id and G.Gear.modifiers(p,b.catalog.items)[1][1]>0,"real equip consumer and mana modifiers")
	var weak=before.duplicate(true);weak.level=1;ck(not G.eligible(weak,model,b,id).ok,"no prelevel purchase in offline store")
	if "131003" in live:ck(not G.eligible(before,model,b,"131003").ok,"wrong-school robe refuses")
	if "136003" in live:
		ck(G.eligible(before,model,b,"136003").ok,"own-school robe admitted")
	var bad=p.duplicate(true);bad[G.KEY].orders[0].ticket="0".repeat(64);ck(G.history(bad,w).is_empty() and not G.eligible(bad,model,b,id).ok,"corrupt last purchase receipt denied")
	var old=model.goods[id].list;model.goods[id].list=[{"cat":"503","flags":0,"old":0}];ck(G.facts(model,b,id).is_empty(),"wrong section flags do not open sale");model.goods[id].list=old
	var b0=Bk.new();b0.setup();ck(G.facts(model,b0,id).is_empty(),"absent consumer source never issues gear")
	var f=FileAccess.open(G.LOCAL,FileAccess.WRITE);f.store_string('{"enabled": false}');f.close();ck(not G.eligible(before,model,b,id).ok and G.A.record(p,id)==mark,"disable refuses new buys, never removes existing piece")
	ck(FileAccess.get_sha256(a[1])==raw and p.wins==before.wins,"read-only old role unchanged");done()
