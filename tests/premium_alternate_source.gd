extends "res://tests/golden_purse_guard.gd"
const Bk=preload("res://rules/rule_book.gd")
const W=Mall.Premium
const Pair=W.Pair
const Pgr=preload("res://game/progression.gd")
const Forge=preload("res://game/quality_smith.gd")
const Convert=preload("res://game/equipment_convert_smith.gd")
const Gear=W.Gear
func fields(p,b,ring,ear)->bool:
	var m=Gear.modifiers(p,b.catalog.items)
	return Gear.speed_parts(p,b.catalog.items)==ring and [m[0][1],m[1][1]]==ear
func done():print("PREMIUM_ALTERNATE_SOURCE ",JSON.stringify({"checks":count,"bad":errors,"save_writes":0}));quit(0 if errors.is_empty() else 1)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-premium-alt-guard-"):quit(3);return
	var path=args[0];var seed=args[1];var hash0=FileAccess.get_sha256(seed);var p=Disk.unpack_slot(Disk.read_json(seed).value).profile;var old=p.duplicate(true);var oldw=Mall.ledger(p)
	var b=Bk.new();b.setup();b.load_accessories(path);b.load_quality(path);b.armor.load_local(path,b.quality_source.armor_grade);b.load_sockets(path);b.load_durability(path);b.load_additions(path)
	var mall=Mall.new();var cv=Convert.new()
	if not ck(mall.prepare(path,true,b) and cv.setup(path,b),"5670 actual quality/addition/wear/socket/shelf and both native exchange directions"):done();return
	var allowed=0
	for id in W.IDS:
		if mall.goods[id].route=="premium_gear":allowed+=1
	if not ck(allowed==25 and mall.goods["564003"].route!="premium_gear","25 unique eligible classes, unsupported source staff not granted"):done();return
	var prog=Pgr.new();prog.setup(b);var f=Forge.new();f.setup(b.quality_source,b.socket_source,b)
	for id in ["141033","151023"]:
		var top=str(int(id)+1);var other="140034" if id=="141033" else "150024";var slot="ring" if id=="141033" else "ear"
		if not ck(b.quality_source.shop_alternates[id].premium_quality_target==top and b.quality_source.target(id)==top and b.quality_source.converted[top].paired_original==other and b.quality_source.conversion_bases.has(id.left(5)+"0"),"all five original grade proofs validated; independent original shop 3→4 line "+id):done();return
		ck(cv.source.rows.get(id,"")=="" and cv.source.rows.get(top,"")==other and cv.source.rows.get(other,"")==top,"no reciprocal grade3 exchange; original grade4 edges conserved")
		var q=mall.quote(p,id)
		if not ck(q.ok,"legitimate immediately wearable original 98 item "+id+": "+str(q)):done();return
		var before=p.duplicate(true);ck(not mall.commit(p,q.token,refuse).ok and p==before,"storage failure leaves UID and money unchanged")
		q=mall.quote(p,id);if not ck(mall.commit(p,q.token,accept).ok,"paid candidate "+id):done();return
		var uid=int(W.A.record(p,id).uid);var ord=p[W.KEY].orders[-1]
		ck(ord.price==98 and ord.id==id and ord.uid==uid and W.A.wear_lost(p,id)==0 and b.wear_source.item_current(id,true) and b.addition_source.item_current(id,true) and b.socket_source.item_current(id,true),"purchase identity, original durability, addition and socket consumer matched")
		if not ck(prog.equip(p,id).ok and Gear.worn(p,slot)==id,"main correct original slot"):done();return
		if id=="141033":ck(fields(p,b,[28,27],[0,0]),"5670 ring speed only, not old name's mana")
		else:ck(fields(p,b,[38,40],[28,40]),"ring remains speed while ear raises mana")
		ck(not Pair.prepare(p,b,"take_mark",id).ok,"one equipped UID cannot also be used in paired slot")
		prog.unequip(p,slot)
		var pair=Pair.new();var take=pair.quote(p,b,"take_mark",id)
		if not ck(take.ok and pair.confirm(p,b,take.token,accept).ok and Pair.inspect(p).slots[slot]==str(uid) and not p.inventory.has(id),"single actual candidate moved to separate UID; original bag pays once"):done();return
		ck(not W.eligible(p,mall,b,id).ok and not prog.equip(p,id).ok,"stored/in-use secondary exact item not sold twice or equipped twice")
		if id=="141033":ck(fields(p,b,[28,27],[0,0]),"second ring same speed exactly once")
		else:ck(fields(p,b,[38,40],[28,40]),"second ear same mana exactly once")
		for op in ["rest","return"]:
			var z=pair.quote(p,b,op,"",str(uid))
			if not ck(z.ok and pair.confirm(p,b,z.token,accept).ok,"exact holder "+op+" "+id):done();return
		var buy=f.quote(p,"buy");if not ck(buy.ok and f.commit(p,buy.token,accept).ok and prog.equip(p,id).ok,"existing physical white stone and equipped target"):done();return
		var up=f.quote(p,"mend",id)
		if not ck(up.ok and f.commit(p,up.token,accept).ok and Gear.worn(p,slot)==top and W.A.record(p,top).get("uid")==uid and not p.inventory.has(id) and p[W.KEY].orders[-1]==ord,"same paid UID genuine grade3→grade4, no copy/exchange on grade3: "+str(up)):done();return
		if id=="141033":ck(fields(p,b,[38,40],[0,0]),"new source speed fields exactly")
		else:ck(fields(p,b,[38,40],[39,59]),"new source mana versus independent speed fields exactly")
	ck(Mall.ledger(p).balance==int(oldw.balance)-196 and p.gold==old.gold-108 and p.wins==old.wins and p[W.KEY].orders.size()==2 and p[W.KEY].orders[0].uid!=p[W.KEY].orders[1].uid,"two original tickets and two sky stones, independent same-owner UIDs; no extra win")
	ck(hash0==FileAccess.get_sha256(seed),"real previous save untouched");done()
