extends "res://tests/personal_item_depot_host.gd"
const Capacity=preload("res://game/personal_depot_expansion.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const LOCAL_FEES=[7,11,13,17,19]
func policy(active:bool,override_first:int=-1):
	var cfg={"mode":"local_prices" if active else "reference_only"}
	for j in LOCAL_FEES.size():cfg["fee_"+str(j+1)]=override_first if j==0 and override_first>=0 else LOCAL_FEES[j]
	var f=FileAccess.open(Capacity.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(cfg));f.close()
func run():
	var ar=OS.get_cmdline_user_args();if ar.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=ar[0];p=Disk.unpack_slot(Disk.read_json(S).value).profile;rev=FileAccess.get_sha256(S);var before=p.duplicate(true);var prior=Wallet.ledger(p)
	if not ck(Capacity.cap(p)==40 and p.wins==3 and prior.balance==103 and prior.earned==200 and prior.spent==97 and p.inventory.get("110010")==3 and not p.has(Capacity.KEY),"three real earlier wins/earned-only wallet; no invented or current funds required"):done();return
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"centercity03") and w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"authored city testing floor, actual original NPC coordinates and source"):done();return
	w.source_quest_requested.connect(entered);for i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"F opens real source bank, actual earned role"):done();return
	for i in 1000:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	pop.more.pressed.emit()
	if not ck(pop.live() and pop.ticket==0 and pop.hint.text.contains("默认只查看") and p==before and not pop.system.prepare(p,"deposit","110010",41).ok,"default source-only mode, fifty slots are not granted on a forty-slot role"):print("DETAIL ",pop.hint.text);done();return
	policy(true,0);pop.more.pressed.emit()
	if not ck(pop.ticket==0 and pop.hint.text.contains("不免费") and p==before,"unset zero tier is disabled and never means free"):done();return
	policy(true);pop.more.pressed.emit();var old=pop.ticket;pop.abort.pressed.emit()
	if not ck(old>0 and not pop.expansion.commit(p,old,pop.live,persist).ok and p==before,"cancel burns no stones or capacity, token cannot replay"):done();return
	pop.more.pressed.emit();policy(true,9);pop.approve.pressed.emit()
	if not ck(p==before and saves==0,"changed price between quote and final confirmation cancels transaction"):done();return
	policy(true);pop.more.pressed.emit();rejected=true;pop.approve.pressed.emit();rejected=false
	if not ck(p==before and saves==0 and FileAccess.get_sha256(S)==rev,"failed write neither pays nor unlocks"):done();return
	var balance=103;var housed=0
	for i in 5:
		var was=Capacity.cap(p);pop.more.pressed.emit();var token=pop.ticket
		if not ck(token>0 and pop.expanding and pop.hint.text.contains("非原服价") and pop.hint.text.contains(str(LOCAL_FEES[i])+"已赚灵石") and Capacity.cap(p)==was,"tier %d exact quote, balance and contents remain unchanged"%int(i+1)):print("DETAIL ",pop.hint.text);done();return
		pop.approve.pressed.emit();balance-=LOCAL_FEES[i]
		var cold=Disk.unpack_slot(Disk.read_json(S).value).profile;var account=Wallet.ledger(cold)
		if not ck(Capacity.cap(cold)==50+10*i and Capacity.history(cold).orders.size()==i+1 and account.get("balance")==balance and account.purchase.kind=="depot_expand_local" and account.purchase.id==str(i+1) and cold.gold==before.gold and not pop.expansion.commit(p,token,pop.live,persist).ok,"tier %d receipt loads cold, exactly ten slots, no coins/inventory grant, no replay"%int(i+1)):print("FAIL_RECORD ",JSON.stringify(cold.get(Capacity.KEY,{}))," ",JSON.stringify(account)," ",pop.hint.text);done();return
		if i==0:
			pop.flip(2);if not ck(pop.shelf[9].disabled==false and pop.shelf[10].disabled and pop.right_arrow.disabled,"stage one third page only slots 41-50 accessible"):done();return
			pop.choose("110010");pop.cell_clicked(9);pop.approve.pressed.emit();housed=int(p.get(Dep.KEY,{}).get("slots",{}).get("50",{}).get("mark",{}).get("uid",0))
			if not ck(housed>0 and p.inventory.get("110010")==2 and not pop.system.prepare(p,"deposit","110010",51).ok,"one actually held accessory deposited in new #50; #51 still not unlocked"):print("DETAIL ",pop.hint.text);done();return
	pop.more.pressed.emit()
	if not ck(pop.ticket==0 and Capacity.cap(p)==90 and Wallet.ledger(p).balance==36 and p.get(Dep.KEY,{}).get("slots",{}).get("50",{}).get("mark",{}).get("uid")==housed,"sixth expansion denied, five distinct receipts, original UID remains in slot50"):done();return
	policy(false);pop.flip(2);pop.cell_clicked(9);pop.approve.pressed.emit()
	if not ck(p.inventory.get("110010")==3 and Add.record(p,"110010").get("uid")==housed and Capacity.cap(p)==90,"disabling new purchases preserves all paid slots, old UID recoverable"):done();return
	pop.flip(4);pop.choose("110010");pop.cell_clicked(9);pop.approve.pressed.emit();var final_=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(Dep.state(final_).slots.get("90",{}).get("mark",{}).get("uid")==housed and not pop.system.prepare(p,"deposit","110010",91).ok and final_.inventory.get("110010")==2 and p.wins==before.wins and p.gold==before.gold and saves==8,"same old UID retained at #90, no #91, no additional charge or replacement"):done();return
	var wrong=final_.duplicate(true);wrong[Capacity.KEY].orders[4].price=20
	ck(Capacity.cap(wrong)==0,"tampered current receipt refuses new storage, not a free unlock")
	print("ACTUAL_DEPOT_EXPANSIONS ",JSON.stringify({"local_test_prices":LOCAL_FEES,"original_prices":"unknown","start":103,"end":36,"wins":p.wins,"uid":housed,"slots":90}));done()
