extends "res://tests/immortal_pack_host.gd"
const Packs=preload("res://game/egg_package.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const E5="10201600"
const E10="10402700"
var old={}
var pending_fixture=""
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("NATIVE_EGG_PACK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func scan_view(parent:Node,stem:String):
	for node in parent.find_children("*","Control",true,false):
		var script=node.get_script()
		if script!=null and script.resource_path.get_file()==stem+".gd" and not node.is_queued_for_deletion():return node
	return null
func current_bag():
	return scan_view(ui.body,"equipment_page")
func bag_open(id:String)->bool:
	var bag=current_bag()
	if bag==null:bag=bag_page()
	if bag==null or not id in bag.owned:return false
	bag.show_purchase(id)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true
	bag._right_click(ev,bag.owned.find(id)%40);await process_frame
	return is_instance_valid(bag.egg_popup) and not bag.egg_popup.is_queued_for_deletion()
func choose_egg(w,e:String)->bool:
	for i in w.selection.item_count:
		if w.selection.get_item_metadata(i)==e and not w.selection.is_item_disabled(i):
			w.selection.select(i);w.selection.item_selected.emit(i);w.preview.pressed.emit();return not w.quote.is_empty()
	return false
func hatch_view()->Node:
	var page=scan_view(ui.body,"capture_page")
	if page==null:return null
	var panel=page.hatch_panel
	var deadline=Time.get_ticks_msec()+45000
	while (panel.service.panel_loading or panel.service.index==null or panel.service.index.pool.phase=="verify") and Time.get_ticks_msec()<deadline:await process_frame
	return panel
func choose_hatch(panel,e:String)->bool:
	for i in panel.species_picker.item_count:
		if panel.species_picker.get_item_metadata(i).egg==e:
			panel.species_picker.select(i);panel.species_picker.item_selected.emit(i)
			return panel.service.quote().get("payment")=="held_egg"
	return false
func lock_now():
	var f=FileAccess.open(SLOT+".next",FileAccess.WRITE);f.store_string("test lock");f.close()
func unlock():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-native-egg-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"fresh isolated copy of actually purchased wallet"):done();return
	old=JSON.parse_string(FileAccess.get_file_as_string(seed));var orig=old.profile;var sha=FileAccess.get_sha256(seed)
	if not ck(orig.inventory.get(P5)==1 and orig.inventory.get(P10)==1 and orig[Immortal.PACK_KEY].counts.get(P5)==1 and orig[Immortal.PACK_KEY].counts.get(P10)==1 and not orig.has(Packs.KEY),"two actual paid package receipts, no already-opened rewards"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual cold saved world"):done();return
	orig=disk().profile.duplicate(true)
	var model=Packs.source(ui.source,ui.growth.initials,true)
	if not ck(Packs.NATIVE_CHOICES.all(func(e):return model.facts.has(e)) and model.pack_rows.has(P5) and model.pack_rows.has(P10) and not model.ledger(ui.profile).is_empty(),"six original faces/births/item bridges and original packages conserved"):done();return
	var tamper=ui.profile.duplicate(true);tamper.inventory[E5]=1
	ck(model.ledger(tamper).is_empty(),"unissued native egg cannot be hatched")
	var bad=ui.profile.duplicate(true);bad.inventory[P5]=0
	ck(model.ledger(bad).is_empty(),"lost/extra package rejected, no forced rewrite")
	if not ck(await bag_open(P5),"actual backpack right-click five-pack"):done();return
	var b=current_bag();var w=b.egg_popup
	if not ck(w.selection.item_count==6 and choose_egg(w,E5),"real six candidates; actual original face and explicit 5-egg quote"):done();return
	var q=w.quote.duplicate(true);w.cancel.pressed.emit();await process_frame
	ck(disk().profile==orig,"cancel real pack untouched")
	if not ck(await bag_open(P5) and choose_egg(current_bag().egg_popup,E5),"reopen and choose same original native"):done();return
	w=current_bag().egg_popup;lock_now();w.confirm.pressed.emit();ck(disk().profile==orig and ui.profile==orig,"open write failure leaves original paid pack and wallet");unlock()
	w.confirm.pressed.emit();await process_frame
	var after=disk().profile
	if not ck(after.inventory.get(E5)==5 and not after.inventory.has(P5) and after.inventory.get(P10)==1 and after.gold==orig.gold and after[Immortal.KEY]==orig[Immortal.KEY] and after.pets==orig.pets,"actual open gives exactly five eggs, no new currency/animals"):done();return
	ck(not model.opened(ui.profile,q).ok,"stale five-pack confirmation cannot reopen")
	if not ck(await bag_open(P10) and choose_egg(current_bag().egg_popup,E10),"actual second ten-pack selects different species"):done();return
	current_bag().egg_popup.confirm.pressed.emit();await process_frame
	var both=disk().profile
	if not ck(both.inventory.get(E5)==5 and both.inventory.get(E10)==10 and not both.inventory.has(P5) and not both.inventory.has(P10) and both.gold==orig.gold and both[Immortal.KEY]==orig[Immortal.KEY],"exact five and ten egg quantities, still same paid currency"):done();return
	ck(not model.ledger(both).is_empty(),"valid aggregate opening receipts conserve paid item counts")
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold reopen eggs, normal incubator entry"):done();return
	var native_uids=[];var collected=[]
	for i in 15:
		var panel=await hatch_view();var e=E5 if i<5 else E10;var goal=5-i if i<5 else 15-i
		if not ck(panel!=null and choose_hatch(panel,e) and panel.face.texture!=null and panel.buy_btn.text=="核对孵化","held egg real choice/portrait "+str(i+1)):done();return
		var before=disk().profile;panel.buy_btn.pressed.emit();var quote=panel.quote_data.duplicate(true)
		if not ck(quote.payment=="held_egg" and quote.price==0 and quote.count==goal and quote.seconds==1 and panel.confirm_btn.text=="确认孵化","one held egg, not a silver purchase "+str(i+1)):done();return
		if i==0:
			panel.cancel_btn.pressed.emit();ck(disk().profile==before and panel.quote_data.is_empty(),"held egg cancel leaves stock")
			panel.buy_btn.pressed.emit();lock_now();panel.confirm_btn.pressed.emit()
			ck(disk().profile==before and ui.profile==before,"held egg write failure no lost stock or serial");unlock();panel.buy_btn.pressed.emit()
		panel.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true);var started=disk().profile
		if not ck(not job.is_empty() and job.held==true and job.paid==0 and int(started.inventory.get(e,0))==goal-1 and started.gold==orig.gold and job.pet.birth6.acquired.native_held==true,"one actual held egg consumed, same wallet "+str(i+1)):done();return
		ck(not panel.service.buy(0,1,quote.species,quote.binding,"held_egg",quote.count,quote.serial).ok,"duplicate start refused "+str(i+1))
		if i==0:
			pending_fixture=ProjectSettings.globalize_path("user://qa-paid-native-pending.json")
			var snapshot=FileAccess.open(pending_fixture,FileAccess.WRITE)
			if snapshot:snapshot.store_buffer(FileAccess.get_file_as_bytes(SLOT));snapshot.close()
			if not ck(click("返回探索") and await reload_world() and ui.profile.egg_hatch.job==JSON.parse_string(JSON.stringify(job)) and click("捕兽与出征") and click("孵化所"),"cold reopen real in-flight zero-silver egg, same UID"):done();return
			panel=await hatch_view()
		var until=Time.get_ticks_msec()+5000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<until:await process_frame
		panel.refresh()
		if i==0:
			var waiting=disk().profile;lock_now();panel.claim_btn.pressed.emit();ck(disk().profile==waiting and ui.profile.egg_hatch.job==waiting.egg_hatch.job,"claim save failure retains exactly same cooked egg");unlock();panel.refresh()
		if not ck(not panel.claim_btn.disabled,"actual claim ready "+str(i+1)+": "+str(panel.service.can_claim())):done();return
		panel.claim_btn.pressed.emit();await process_frame
		var pet=ui.profile.pets.get(job.id,{})
		if not ck(not pet.is_empty() and JSON.parse_string(JSON.stringify(pet.birth6))==JSON.parse_string(JSON.stringify(job.pet.birth6)) and not pet.deployed and ui.profile.egg_hatch.job.is_empty() and not pet.birth6.uid in native_uids,"real unique reserve claim "+str(i+1)):done();return
		native_uids.append(pet.birth6.uid);collected.append(job.id)
		var page=scan_view(ui.body,"capture_page")
		if not ck(not page.system.deploy_preview(ui.profile,job.id).ok and ui.book.egg_catalog.combat_pet(pet).is_empty(),"missing native body never admitted to combat "+str(i+1)):done();return
		if i<14:
			page.select_tab(4);await process_frame
	var final=disk().profile
	if not ck(native_uids.size()==15 and final.pets.size()==orig.pets.size()+15 and final.inventory.get(E5,0)==0 and final.inventory.get(E10,0)==0 and final.gold==orig.gold and final[Immortal.KEY]==orig[Immortal.KEY] and final.wins==orig.wins,"15 distinct original reserve births, no further silver/currency/XP"):done();return
	if not ck(click("返回探索") and await reload_world() and ui.profile[Packs.KEY]==final[Packs.KEY] and collected.all(func(id):return ui.profile.pets[id].birth6==final.pets[id].birth6),"cold durable unique identities, inventory and aggregate ledger"):done();return
	ck(FileAccess.get_sha256(seed)==sha,"paid source save copy unmodified")
	evidence={"input_slot_sha":sha,"all_uids":native_uids,"qty5":5,"qty10":10,"silver_before":orig.gold,"silver_after":final.gold,"coin_before":orig[Immortal.KEY].balance,"coin_after":final[Immortal.KEY].balance,"native_models_missing":true,"final_slot":ProjectSettings.globalize_path(SLOT),"pending_fixture":pending_fixture,"seconds":"isolated 1s only; production original existing local duration"}
	done()
