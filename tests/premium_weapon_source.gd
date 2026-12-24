extends "res://tests/golden_purse_guard.gd"
const Bk=preload("res://rules/rule_book.gd")
const S=preload("res://game/school_weapon.gd")
const W=Mall.Premium
const T=W.Titles
const Sword=preload("res://game/iron_weapon.gd")
const Forge=preload("res://game/quality_smith.gd")
func done():print("PREMIUM_WEAPON_SOURCE ",JSON.stringify({"n":count,"bad":errors,"disk_role_writes":0}));quit(0 if errors.is_empty() else 1)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-premium-weapon-guard-"):quit(3);return
	var oldhash=FileAccess.get_sha256(a[1]);var p=Disk.unpack_slot(Disk.read_json(a[1]).value).profile
	var b=Bk.new();b.setup();b.load_accessories(a[0]);b.load_quality(a[0]);b.armor.load_local(a[0],b.quality_source.armor_grade);b.load_sockets(a[0])
	var m=Mall.new()
	if not ck(m.prepare(a[0],true,b),"prepare real 5670 equipment and right-hand consumer"):done();return
	var ready=[];var no_goods=[]
	for id in W.IDS:
		if m.goods[id].route=="premium_gear":ready.append(id)
		else:no_goods.append(id)
	print("PREMIUM_WEAPON_COVERAGE ",JSON.stringify([ready,no_goods]))
	if not ck(ready.size()==25 and no_goods==["564003"],"exact six schools: seven right hands, 18 armor/accessories; unsupported staff still locked"):done();return
	for cls in T.SCHOOLS:
		var o=W.facts(m,b,cls+"003",true)
		ck(o.get("school")==T.SCHOOLS[cls] and o.get("slot")=="right_hand","valid item/grade/owner school/weapon consumer for "+cls)
	var id="570003";var target="570004";var x=m.quote(p,id)
	if not ck(x.ok,"earned six-school role original dagger actual translated ready: "+str(x)):done();return
	var before=p.duplicate(true)
	ck(not m.commit(p,x.token,refuse).ok and p==before,"failed persistence keeps wallet and no right-hand license")
	x=m.quote(p,id);var r=m.commit(p,x.token,accept)
	if not ck(r.ok,"immutable actual 98 candidate: "+str(r)):done();return
	var uid=int(W.A.record(p,id).uid);var receipt=p[W.KEY].orders[0]
	ck(Mall.ledger(p).balance==5 and T.issued(p,id) and S.available(p,id) and not p.get(S.RECEIPTS,{}).has(id) and p.gold==216 and p[T.KEY].titles[str(uid)].ticket==receipt.ticket,"correct native class and owner, independent signed original ticket not silver-shop license")
	var other=p.duplicate(true);other[T.KEY].titles[str(uid)].ticket="b".repeat(64);ck(not T.issued(other,id),"foreign historical ticket denied")
	other=p.duplicate(true);other.inventory[id]=2;ck(not T.issued(other,id),"duplicate unmarked item cannot become second licensed dagger")
	other=p.duplicate(true);other[T.KEY].titles[str(uid)].item="420003";ck(not T.issued(other,id),"wrong-school title denied")
	var s=S.new()
	if not ck(s.load_catalog(a[0],p,b.quality_source.weapon_grade) and s.select_item(id),"real class-specific right-hand consumer selects signed exact dagger"):done();return
	var h=s.quote(p,"wear");if not ck(h.ok,"actual wear quote "+str(h)):done();return
	if not ck(s.commit(p,accept).ok and S.hand(p)==id and s.equipped_state(p,true).ok,"actual second-checked rank/wear/durability"):done();return
	var forge=Forge.new();forge.setup(b.quality_source,b.socket_source,b)
	var buy=forge.quote(p,"buy")
	if not ck(buy.ok and forge.commit(p,buy.token,accept).ok and p.gold==162,"existing local silver buys physical white quality stone; no funds grant"):done();return
	var up=forge.quote(p,"mend",id)
	if not ck(up.ok,"legal native quality edge: "+str(up)):done();return
	var saved=p.duplicate(true);var bad=forge.commit(p,up.token,refuse);ck(not bad.ok and saved==p,"stale/failed save leaves original title and stone")
	up=forge.quote(p,"mend",id);var changed=forge.commit(p,up.token,accept)
	if not ck(changed.ok,"real upgrade consumer with independent UID: "+str(changed)):done();return
	ck(S.hand(p)==target and not p.inventory.has(id) and p.inventory.get(target)==1 and int(W.A.record(p,target).uid)==uid and T.issued(p,target) and not T.issued(p,id) and p.get(S.RECEIPTS,{}).is_empty(),"real mark follows 570003→570004; no normal-store rights ever issued")
	ck(p[W.KEY].orders.size()==1 and p[W.KEY].orders[0]==receipt and p.gold==162 and Mall.ledger(p).balance==5,"store history remains original, no extra payment on upgrade")
	ck(FileAccess.get_sha256(a[1])==oldhash,"source old save unchanged");done()
