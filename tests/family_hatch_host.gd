extends "res://tests/direct_spirit_egg_host.gd"
const Family=preload("res://game/family_incubator.gd")
const FUI=preload("res://app/family_hatch_window.gd")
const WATER="海洋系"
const BOBO="10100300"
const KNIFE="10100800"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FAMILY_HATCH_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func open_family():
	var panel=await hatch_view()
	if panel==null:return null
	var b=panel.find_child("FamilyHatchOpen",true,false)
	if b==null:return null
	b.pressed.emit();await process_frame
	return panel.family_popup
func pick(w,f:String,e:String)->bool:
	w.tabs[f].pressed.emit()
	for i in w.entry.item_count:
		if w.entry.get_item_metadata(i)==e:w.entry.select(i);w.entry.item_selected.emit(i);return true
	return false
func run():
	root.size=Vector2i(1280,800);var seed="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-family-egg-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"only use a new isolated copy of M59 cold play"):done();return
	var hash0=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(p.pets.size()==20 and p.inventory.get(KNIFE)==1 and p.wins==10 and DirectWallet.ledger(p).balance==34 and not p.has(Family.KEY),"20 real roster, one held red-knife, 34 earned spirit and no initialized family grid"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100});write_opt(Hatch.OVER,{"seconds":1})
	if not ck(Family.cfg().seconds==10800,"production default is three declared offline hours"):done();return
	write_opt(Family.OVER,{"seconds":45})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"actual 5670 ordinary world -> incubator"):done();return
	var w=await open_family()
	if not ck(w!=null and w.tabs.size()==4 and w.cells.size()==10 and w.hub.empty_slots(ui.profile,WATER).size()==10 and pick(w,WATER,KNIFE) and w.face.texture!=null,"visible four family tabs, ten cells, original red-knife DDS"):done();return
	w.preview_held.pressed.emit()
	if not ck(w.quote.get("slots")==["海洋系:0"] and w.quote.total==0 and w.quote.seconds==45,"select existing red knife, slot zero without payment; test-only 45s"):done();return
	var prior=FileAccess.get_sha256(SLOT);lock_now();w.confirm.pressed.emit();unlock()
	if not ck(FileAccess.get_sha256(SLOT)==prior and disk().profile.inventory.get(KNIFE)==1 and not disk().profile.has(Family.KEY) and w.msg.text.contains("保存失败"),"failed actual GUI write preserves owned egg, no active private-grid record"):done();return
	w.preview_held.pressed.emit();w.confirm.pressed.emit()
	var s=disk().profile;var j=s[Family.KEY].slots["海洋系:0"]
	if not ck(s[DirectWallet.KEY].balance==34 and not s.inventory.has(KNIFE) and j.pet.name=="红刀" and j.due-j.started==45 and s.egg_hatch==p.egg_hatch,"held original converted exactly once, old single-slot state byte-equivalent"):done();return
	if not ck(pick(w,WATER,BOBO) and w.hub.empty_slots(ui.profile,WATER).size()==9,"different source species in same family"):done();return
	w.shortcuts[0].pressed.emit();w.preview_exchange.pressed.emit()
	if not ck(w.quantity.value==9 and w.quote.get("total")==18 and w.quote.slots.size()==9,"actual all button binds 9 free ocean places not 10 affordable"):done();return
	var q=w.quote.duplicate(true);prior=FileAccess.get_sha256(SLOT);w.cancel_btn.pressed.emit()
	if not ck(FileAccess.get_sha256(SLOT)==prior and disk().profile[Family.KEY].slots.size()==1,"cancel direct-to-slot exchange does not debit/occupy"):done();return
	w.preview_exchange.pressed.emit();lock_now();w.confirm.pressed.emit();unlock()
	if not ck(FileAccess.get_sha256(SLOT)==prior and DirectWallet.ledger(ui.profile).balance==34 and w.hub.state(ui.profile).slots.size()==1,"nine paid/placed candidates discarded as one on real write failure"):done();return
	w.preview_exchange.pressed.emit();w.confirm.pressed.emit();s=disk().profile
	if not ck(s[DirectWallet.KEY].balance==16 and s[Family.KEY].slots.size()==10 and not s.inventory.has(BOBO) and FileAccess.get_sha256(SLOT+".bak")==prior and s[Packs.DIRECT_KEY].receipts.size()==14,"one actual payment and place: 9 × 2, nine independent receipts, no intermediate held items"):done();return
	if not ck(w.preview_exchange.disabled and not w.hub.place(s,q).ok and not w.hub.quote(s,WATER,BOBO,1,"exchange").ok,"full family blocks purchases, even after maturity but before collection"):done();return
	if not ck(pick(w,"人形系","10200600") and not w.preview_exchange.disabled and w.hub.empty_slots(ui.profile,"人形系").size()==10,"different family is not blocked by full water family"):done();return
	w.preview_exchange.pressed.emit();w.confirm.pressed.emit();s=disk().profile
	var human=s[Family.KEY].slots["人形系:0"];var shown=s[Family.KEY].slots["海洋系:1"]
	if not ck(human.pet.name=="炒王" and s[DirectWallet.KEY].balance==14 and s[Family.KEY].slots.size()==11 and j.pet.birth6.uid!=shown.pet.birth6.uid,"eleven simultaneous independent eggs, another type and family, full owned receipts"):done();return
	w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"genuine close and cold boot with parallel jobs"):done();return
	w=await open_family();w.tabs[WATER].pressed.emit();w.cells[0].pressed.emit()
	var stop=Time.get_ticks_msec()+50000
	while w.claim.disabled and Time.get_ticks_msec()<stop:await process_frame
	w.refresh()
	if not ck(not w.claim.disabled and w.cells[0].icon!=null and ui.profile[Family.KEY].slots["海洋系:0"].due==j.due and ui.profile[Family.KEY].slots["海洋系:1"].pet.birth6.uid==shown.pet.birth6.uid,"real elapsed deadline across cold re-open; the same birth and native portrait remain"):done();return
	prior=FileAccess.get_sha256(SLOT);lock_now();w.claim.pressed.emit();unlock()
	if not ck(FileAccess.get_sha256(SLOT)==prior and not ui.profile.pets.has(j.id) and ui.profile[Family.KEY].slots.size()==11,"failed claim write preserves mature slot and UID"):done();return
	w.claim.pressed.emit();w.claim.pressed.emit()
	s=disk().profile
	if not ck(s.pets[j.id].birth6.uid==j.pet.birth6.uid and s.pets.size()==21 and s[Family.KEY].slots.size()==10 and not s[Family.KEY].slots.has("海洋系:0") and not s.pets[j.id].deployed,"exactly one real held red knife claimed; other ten continue"):done();return
	w.cells[1].pressed.emit();w.claim.pressed.emit();s=disk().profile
	if not ck(s.pets[shown.id].type_id=="100300" and s.pets[shown.id].birth6.uid==shown.pet.birth6.uid and s.pets.size()==22 and s[Family.KEY].slots.size()==9,"other real species collected independently; rest stay put"):done();return
	w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and ui.profile[Family.KEY].slots.size()==9 and ui.profile.pets[j.id].birth6.uid==j.pet.birth6.uid and ui.profile[Family.KEY].slots["人形系:0"].pet.birth6.uid==human.pet.birth6.uid and ui.profile.wins==10 and ui.profile.gold==p.gold and DirectWallet.ledger(ui.profile).balance==14 and FileAccess.get_sha256(seed)==hash0,"final true cold state preserves 22 pets, 9 remaining eggs, old source unchanged"):done();return
	evidence={"actual_before":{"held":1,"spirit":34,"roster":20},"actual_after":{"spirit":14,"roster":22,"other_eggs":9},"initial_slots":40,"full_ocean":10,"max_parallel_in_receipt":11,"normal_seconds":10800,"host_test_seconds":45,"slot":ProjectSettings.globalize_path(SLOT)};done()
