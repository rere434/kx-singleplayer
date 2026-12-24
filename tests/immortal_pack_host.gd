extends "res://tests/immortal_vessel_host.gd"
const P5="2007985"
const P10="2007998"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("IMMORTAL_PACK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func select_good(k,id:String)->bool:
	for i in k.catalogue.item_count:
		if k.catalogue.get_item_metadata(i)==id:
			k.catalogue.select(i);k.catalogue.item_selected.emit(i);return k.pot_btn.visible
	return false
func start_seed()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var limit=Time.get_ticks_msec()+180000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<limit:await process_frame
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world"
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-immortal-pack-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated actual M51 cold save copy"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(old.profile.wins>=10 and old.profile[Immortal.KEY].used==2 and not old.profile.has(Immortal.PACK_KEY),"actual M51 earned wallet / two refinements, no package yet"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and open_vessel(),"actual saved world and existing daily仙元 panel"):done();return
	var k=vessel();var m=k.model;var orig=old.profile[Immortal.KEY]
	if not ck(m.pack_sig.length()==64 and m.catalog.size()==41 and m.ledger(ui.profile,Immortal.Rest.now()).balance==orig.balance and Immortal.purchased(ui.profile,ui.source,P5)==0 and Immortal.purchased(ui.profile,ui.source,P10)==0,"no migration gift, old coin spent still exactly valid"):done();return
	var need=maxi(2,25-int(orig.balance))
	if not ck(await wait_energy(need),"actual new runtime earns needed coin"):done();return
	k.timer_btn.pressed.emit();await process_frame
	var before=disk().profile;var coins=m.ledger(before,Immortal.Rest.now())
	if not ck(coins.balance>=25,"actual persisted source-earned funds for two original packs"):done();return
	k.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
	if not ck(select_good(k,P5) and not k.pot_btn.disabled and m.pack_ready(ui.profile,P5,ui.growth),"actual six original egg/portrait consumer readiness gates five-pack"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	k.pot_btn.pressed.emit();ck(disk().profile==before and not ui.profile.has(Immortal.PACK_KEY),"actual write failure no debit/no original pack")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	k.pot_btn.pressed.emit();await process_frame
	var first=disk().profile
	if not ck(first.inventory[P5]==1 and not first.inventory.has(P10) and first[Immortal.KEY].balance==coins.balance-10 and Immortal.purchased(first,ui.source,P5)==1 and Immortal.purchased(first,ui.source,P10)==0,"actual first original5-pack at exact10, wallet counts once"):done();return
	if not ck(select_good(k,P10) and not k.pot_btn.disabled,"actual other original10-pack uses separate identity"):done();return
	k.pot_btn.pressed.emit();await process_frame
	var both=disk().profile
	if not ck(both.inventory[P5]==1 and both.inventory[P10]==1 and both[Immortal.KEY].balance==coins.balance-20 and both[Immortal.KEY].spent==before[Immortal.KEY].spent+20 and Immortal.purchased(both,ui.source,P5)==1 and Immortal.purchased(both,ui.source,P10)==1,"actual second10-pack exact same10 price, both separate receipts"):done();return
	var tx=both[Immortal.PACK_KEY]
	ck(tx.last.id==P10 and tx.last.serial==2 and tx.last.uid!=first[Immortal.PACK_KEY].last.uid and tx.counts[P5]==1 and tx.counts[P10]==1,"original pack purchase cumulative ledger and last distinct nonce")
	ck(both.pets==before.pets and both.wins==before.wins and both.gold==before.gold and both.xp==before.xp and not both.inventory.has("10402700"),"mall never auto-opens pack or creates eggs/pets/XP")
	var bad=both.duplicate(true);bad.inventory[P5]+=1
	ck(Immortal.purchased(bad,ui.source,P5)==-1 and m.ledger(bad,Immortal.Rest.now()).is_empty(),"unearned extra pack rejected, no source bypass")
	k.close()
	if not ck(await reload_world() and open_vessel(),"cold reopen actual two purchased packs"):done();return
	var saved=disk().profile
	ck(saved[Immortal.PACK_KEY]==tx and saved[Immortal.KEY]==both[Immortal.KEY] and Immortal.purchased(saved,ui.source,P5)==1 and Immortal.purchased(saved,ui.source,P10)==1,"cold original money/purchased package receipts exact, ready for explicit opening")
	evidence={"purchased":{"5":saved.inventory[P5],"10":saved.inventory[P10]},"source_pack_digest":tx.source,"balance":saved[Immortal.KEY].balance,"total_pack_debit":20,"real_consumer_path":Immortal.PACK_CONSUMER,"location":ProjectSettings.globalize_path(SLOT)}
	done()
