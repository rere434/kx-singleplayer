extends "res://tests/immortal_pack_host.gd"
const P30="2014804"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("IMMORTAL_OFFICER_PACK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-immortal-office-pack-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated real previously acquired old-package slot"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed));var p=old.profile
	if not ck(p.has(Immortal.PACK_KEY) and p[Immortal.PACK_KEY].counts[P5]==1 and p[Immortal.PACK_KEY].counts[P10]==1 and not p.has(Immortal.OFFICE_PACK_KEY),"known real M52 purchased both old packs, no third"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and open_vessel(),"actual previous M52 role and source currency interface"):done();return
	var k=vessel();var m=k.model;var start=m.ledger(ui.profile,Immortal.Rest.now())
	if not ck(m.office_pack_sig.length()==64 and m.catalog[P30].price==50 and m.pack_sig==p[Immortal.PACK_KEY].source and Immortal.purchased(ui.profile,ui.source,P30)==0 and start.balance==p[Immortal.KEY].balance,"original new 50-price source independently verified; old identical hash/ledger"):done();return
	var need=maxi(1,50-int(start.balance))
	if not ck(await wait_energy(need),"actual elapsed game runtime earns needed original currency"):done();return
	k.timer_btn.pressed.emit();await process_frame
	var before=disk().profile
	if not ck(before[Immortal.KEY].balance>=50,"actual claimed 50+ currency per game clock"):done();return
	k.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
	if not ck(select_good(k,P30) and not k.pot_btn.disabled and m.pack_ready(ui.profile,P30,ui.growth),"actual distinct thirty-egg consumer ready"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	k.pot_btn.pressed.emit();await process_frame
	ck(disk().profile==before and not ui.profile.has(Immortal.OFFICE_PACK_KEY),"failed actual saved transaction no 50 debit or third pack")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	k.pot_btn.pressed.emit();await process_frame
	var bought=disk().profile
	if not ck(bought.inventory[P30]==1 and bought[Immortal.KEY].balance==before[Immortal.KEY].balance-50 and bought[Immortal.KEY].spent==before[Immortal.KEY].spent+50 and bought[Immortal.OFFICE_PACK_KEY].count==1 and bought[Immortal.PACK_KEY]==before[Immortal.PACK_KEY] and Immortal.purchased(bought,ui.source,P5)==1 and Immortal.purchased(bought,ui.source,P10)==1 and Immortal.purchased(bought,ui.source,P30)==1,"actual exact50 paid; original two receipts unchanged; one new independent purchase"):done();return
	ck(bought.pets==before.pets and bought.xp==before.xp and bought.wins==before.wins and not bought.inventory.has("10200600"),"no auto-opening, pets, wrong chef species or XP")
	var rx=bought[Immortal.OFFICE_PACK_KEY]
	ck(rx.source==m.office_pack_sig and rx.last.serial==1 and rx.last.uid.length()==64,"genuine unique third payment receipt")
	var bad=bought.duplicate(true);bad.inventory[P30]=2
	ck(Immortal.purchased(bad,ui.source,P30)==-1 and m.ledger(bad,Immortal.Rest.now()).is_empty(),"extra unearned third package rejected")
	k.close()
	if not ck(await reload_world() and open_vessel(),"actual cold reopen currency and original bag"):done();return
	var after=disk().profile
	ck(after[Immortal.OFFICE_PACK_KEY]==rx and after[Immortal.PACK_KEY]==bought[Immortal.PACK_KEY] and after[Immortal.KEY]==bought[Immortal.KEY] and Immortal.purchased(after,ui.source,P30)==1,"third payment and two older exact receipts cold")
	evidence={"price":50,"pack":P30,"held":after.inventory[P30],"balance":after[Immortal.KEY].balance,"source":rx.source,"location":ProjectSettings.globalize_path(SLOT)}
	done()
