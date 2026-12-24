extends "res://tests/direct_spirit_egg_host.gd"
const EGG="10100800"
var writes=0
var original_writer:Callable
func count_writer(candidate:Dictionary)->Dictionary:
	writes+=1;return original_writer.call(candidate)
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BATCH_EGG_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var seed="";var paid="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		if a.begins_with("--resume-paid="):paid=a.trim_prefix("--resume-paid=")
	if not ck(home.get_file().begins_with("kx-batch-egg-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated copy of an actual earned-wallet slot"):done();return
	var original_sha=FileAccess.get_sha256(seed);var orig=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(orig.wins==10 and orig.pets.size()==18 and orig[Packs.DIRECT_KEY].receipts.size()==2 and DirectWallet.ledger(orig).balance==43 and orig.inventory.get(EGG,0)==0,"ten genuine victories with 43 earned spirit left and two prior individually hatched originals"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100});write_opt(Hatch.OVER,{"seconds":1})
	if not ck(Packs.batch_limit()==10,"local default ten, not an asserted historical limit"):done();return
	write_opt(Packs.BATCH_OVERRIDE,{"max_count":5})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(paid if paid!="" else seed));f.close()
	if paid!="":
		var paid_sha=FileAccess.get_sha256(paid);var cold=disk().profile;var balance=DirectWallet.ledger(cold)
		if not ck(balance.balance==34 and balance.count==5 and cold.inventory.get(EGG)==3 and cold.pets.size()==18 and FileAccess.get_sha256(paid+".bak")==original_sha,"resume exact single-write paid checkpoint; prior cold source is its untouched backup"):done();return
		if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"cold actual paid batch world and stock"):done();return
		await hatch_paid(seed,original_sha,orig,balance)
		ck(FileAccess.get_sha256(paid)==paid_sha,"resumed completed paid archive untouched")
		done();return
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"actual world and incubator"):done();return
	var panel=await hatch_view();panel.spirit_btn.pressed.emit();await process_frame
	var w=panel.direct_popup;original_writer=w.writer;w.writer=Callable(self,"count_writer")
	if not ck(w.quantity.max_value==5 and w.quantity.value==1 and choose_direct(w,EGG) and not w.quote.has("count"),"actual quantity control uses local five and preserves legacy single quote"):done();return
	w.presets[0].pressed.emit()
	if not ck(w.quantity.value==5 and w.presets[10].disabled and not w.presets[5].disabled,"original 2/5/10/all shortcuts respect current cap, all does not immediately spend"):done();return
	w.presets[2].pressed.emit()
	if not ck(w.quantity.value==2 and w.quote.is_empty() and writes==0,"quick amount 2 only, no silent purchase"):done();return
	w.quantity.value=3
	if not ck(w.quote.is_empty() and choose_direct(w,EGG) and w.quote.count==3 and w.quote.price==3 and w.quote.total==9 and w.feedback.text.contains("3枚 × 3 = 9"),"changing amount invalidates old single quote; UI explicitly prices three at 3"):done();return
	var stale=w.quote.duplicate(true);var pre_hash=FileAccess.get_sha256(SLOT)
	w.cancel.pressed.emit()
	if not ck(writes==0 and FileAccess.get_sha256(SLOT)==pre_hash and not w.model.purchase_direct(ui.profile,stale).ok,"cancel creates no receipts and batch cannot be submitted as one egg"):done();return
	w.quantity.value=5
	if not ck(not choose_direct(w,"10403100") and w.quote.is_empty() and w.feedback.text.contains("50") and w.feedback.text.contains("43") and writes==0,"insufficient for entire five; no partial four sold"):done();return
	if not ck([0,-1,1,1.5,6,999,"3"].all(func(x):return not w.model.quote_direct_batch(ui.profile,EGG,x).ok),"out-of-range or non-integral quantities rejected"):done();return
	if not ck(["10211900","10100910","10211600"].all(func(id):return not w.model.quote_direct_batch(ui.profile,id,2).ok),"restricted, price-conflict and historical unbridged fire horse remain rejected"):done();return
	write_opt(Packs.BATCH_OVERRIDE,{"max_count":0})
	if not ck(Packs.batch_limit()==0 and not w.model.purchase_direct_batch(ui.profile,stale).ok and w.model.quote_direct(ui.profile,EGG).ok,"broken batch override closes batch only; older single remains usable"):done();return
	write_opt(Packs.BATCH_OVERRIDE,{"max_count":5})
	var wrong=stale.duplicate(true);wrong.total=3
	if not ck(not w.model.purchase_direct_batch(ui.profile,wrong).ok and writes==0,"edited total cannot reduce a verified price"):done();return
	w.quantity.value=3
	if not ck(choose_direct(w,EGG),"new quote for actual three"):done();return
	lock_now();w.confirm.pressed.emit();unlock()
	if not ck(writes==1 and FileAccess.get_sha256(SLOT)==pre_hash and same(ui.profile,disk().profile) and w.feedback.text.contains("保存失败"),"one deliberately blocked real disk write changed no currency, stock or receipt"):done();return
	w.confirm.pressed.emit();await process_frame
	var after=disk().profile;var wallet=DirectWallet.ledger(after)
	if not ck(writes==2 and FileAccess.get_sha256(SLOT+".bak")==pre_hash and wallet.balance==34 and wallet.earned==48 and wallet.spent==14 and wallet.count==5 and after.inventory[EGG]==3,"one successful save from the unchanged prior backup; exactly 43→34, all three held"):done();return
	var r=after[Packs.DIRECT_KEY].receipts;var all_uids=[]
	for i in [3,4,5]:
		var item=r.get(str(i),{})
		if not ck(item.get("id")==EGG and item.get("price")==3 and item.get("binding")==stale.binding and item.get("uid") not in all_uids,"individual full-price receipt #%d"%i):done();return
		all_uids.append(item.uid)
	if not ck(same(r["1"],orig[Packs.DIRECT_KEY].receipts["1"]) and same(r["2"],orig[Packs.DIRECT_KEY].receipts["2"]) and same(after.pets,orig.pets) and orig.gold==after.gold,"old individual receipts, roster and silver untouched"):done();return
	w.confirm.pressed.emit()
	if not ck(writes==2 and not w.model.purchase_direct_batch(ui.profile,stale).ok and disk().profile[DirectWallet.KEY].balance==34,"replay/double confirm cannot respend or mint stock"):done();return
	w.close_btn.pressed.emit();await process_frame
	if not ck(click("返回探索") and await reload_world() and ui.profile.inventory[EGG]==3 and DirectWallet.ledger(ui.profile).balance==34 and click("捕兽与出征") and click("孵化所"),"full cold reload contains all three actual held originals, no partial intermediate state"):done();return
	await hatch_paid(seed,original_sha,orig,wallet);done()
func hatch_paid(seed:String,original_sha:String,orig:Dictionary,wallet:Dictionary):
	var panel
	var animals=[]
	for i in 2:
		panel=await hatch_view()
		if not ck(panel!=null and choose_hatch(panel,EGG),"paid same-species egg %d selected"%(i+1)):return
		panel.buy_btn.pressed.emit()
		if not ck(panel.quote_data.get("price")==0 and panel.quote_data.get("count")==3-i,"paid egg does not charge again"):return
		panel.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true)
		if not ck(job.get("held")==true and job.pet.type_id=="100800" and ui.profile.inventory[EGG]==2-i,"one egg to one real 红刀 individual"):return
		var stop=Time.get_ticks_msec()+7000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<stop:await process_frame
		panel.refresh()
		if not ck(not panel.claim_btn.disabled,"actual incubation elapsed"):return
		panel.claim_btn.pressed.emit();await process_frame
		var animal=disk().profile.pets.get(job.id,{})
		if not ck(animal.get("name")=="红刀" and animal.birth6.uid==job.pet.birth6.uid and not animal.deployed and not animals.any(func(a):return a.uid==animal.birth6.uid),"independent persisted red knife, no fabricated deployment"):return
		animals.append({"id":job.id,"uid":animal.birth6.uid})
		if i==0:scan_view(ui.body,"capture_page").select_tab(4);await process_frame
	if not ck(click("返回探索") and await reload_world() and animals.all(func(a):return ui.profile.pets[a.id].birth6.uid==a.uid) and ui.profile.pets.size()==20 and ui.profile.inventory.get(EGG)==1 and same(ui.profile[DirectWallet.KEY],wallet) and ui.profile.gold==orig.gold and ui.profile.wins==10 and FileAccess.get_sha256(seed)==original_sha,"final cold same two births + one held equals three; original read-only seed intact"):return
	evidence={"source":"real ten-win save","wallet":[43,34],"count":3,"price_each":3,"successful_writes_at_purchase":1,"receipts":[3,4,5],"hatched":animals,"left_held":1,"silver_change":0,"slot":ProjectSettings.globalize_path(SLOT)}
