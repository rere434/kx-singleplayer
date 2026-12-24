extends "res://tests/ordinary_capture_host.gd"
const Drop=preload("res://game/cargo_loss.gd")
const Move=preload("res://game/cargo_movement.gd")
const Raw=preload("res://game/raw_collection.gd")
const Fields=preload("res://game/field_encounters.gd")
const CargoCompare=preload("res://quests/bamboo_trial/trial.gd")
var phase="boot";var result_evidence={}
func finish():
	if phase!="complete" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("CARGO_DEATH_HOST ",JSON.stringify({"passed":passed,"errors":failures,"phase":phase,"evidence":result_evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func put_(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func press(b)->bool:
	if b==null or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func actual_defeat()->bool:
	var until=Time.get_ticks_msec()+220000
	var steps=0
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		if not ui.battle_presentation_blocked():
			var actor=str(ui.sim.actor)
			if actor.begins_with("enemy"):ui.auto_t.timeout.emit();steps+=1
			elif actor!="":
				if click("防御"):steps+=1
		await process_frame
	var snap=ui.sim.snapshot()
	print("CARGO_REAL_DEFEAT ",JSON.stringify({"result":snap.result,"round":snap.round,"actions":steps,"hero_hp":ui.sim.units.hero1.hp,"actual_death":Drop.actual_death(ui.profile,snap,int(ui.sim.book.values.max_rounds))}))
	return ui.sim.result=="lose" and Drop.actual_death(ui.profile,snap,int(ui.sim.book.values.max_rounds))
func go_cell(dest:Vector2i)->bool:
	if not ui.world_view.move_to_cell(dest,false,true):return false
	for i in 1024:
		ui.world_view._process(.08)
		await process_frame
		if ui.world_view.state().steps_left==0:break
	return ui.world_view.state().cell==[dest.x,dest.y]
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	var seed="";var source="";var extra="";var resume="--resume-pickup" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--before="):seed=arg.trim_prefix("--before=")
		elif arg.begins_with("--source="):source=arg.trim_prefix("--source=")
		elif arg.begins_with("--supplement="):extra=arg.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-cargo-death-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT)==resume and FileAccess.file_exists(seed),"isolated actual prior loaded 15k slot"):finish();return
	var original=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var hash=FileAccess.get_sha256(seed);var s=Move.status(original)
	if not ck(s.ok and s.loaded and s.vehicle=="840021" and s.cargo==15000 and not original.has(Drop.KEY),"actual old loaded up-level cart, no prior drop record"):finish();return
	var pre={}
	if not resume:
		put_("user://connection.json",JSON.stringify({"root":source,"supplement":extra}))
		# Existing supported testing override only; no HP or enemy result injection.
		put_(Fields.PATCH,'{"maps":{"bamboo":{"stat_percent":150}}}')
		var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	else:
		var saved_profile=disk().profile;var drops=Drop.pending(saved_profile)
		if not ck(drops.size()==1 and saved_profile.gold==original.gold and saved_profile.wins==original.wins and saved_profile[Raw.KEY].cargo.is_empty() and CargoCompare.same_data(drops[0].cargo,original[Raw.KEY].cargo) and drops[0].vehicle=="840021" and drops[0].vehicle_uid==Drop.cart_uid(original,"840021") and not str(drops[0].battle_id).begins_with("isolated"),"resume actual already committed true death receipt only; no duplicate battle"):finish();return
		pre=drops[0]
	if not ck(await start_host() and choose_map("bamboo") and ui.world_view.state().tile_present==120 and ui.world_view.state().tile_references==120 and Drop.config().enabled,"actual full bamboo original tiles, default cargo death enabled"):finish();return
	var world=ui.world_view.state();var cell=Vector2i(world.cell[0],world.cell[1]);var proof=Drop.world_proof(ui.world_view,source,extra);var dd={};var entry={}
	if not ck(not proof.is_empty() and proof.domain=="202","actual original unique map domain and reachable foothold"):finish();return
	if resume:
		dd=pre;entry={"vehicle_uid":dd.vehicle_uid,"battle_id":dd.battle_id}
		cell=Vector2i(int(dd.cell[0]),int(dd.cell[1]))
		if not ck(Drop.matching(dd,proof,true) and Move.status(ui.profile).cargo==0 and Drop.pending(ui.profile).size()==1,"actual cold host at source drop tile; not automatically recovered"):finish();return
	else:
		phase="battle"
		if not ck(click("进入斗法") and not ui.field_previous.get("custom",false) and not ui.field_previous.get("drill",false) and not ui.field_previous.get("cargo_death_entry",{}).is_empty(),"actual ordinary loaded battle with captured pre-death source proof"):finish();return
		entry=ui.field_previous.cargo_death_entry;var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		var prior_file=FileAccess.get_sha256(SLOT)
		if not ck(DirAccess.make_dir_absolute(lock)==OK,"isolated actual save-lock while ordinary battle in progress"):finish();return
		var lost=await actual_defeat()
		# Actual defeat is required; no failure receipt on max-round/escape.
		if lost:ui.refresh_battle()
		DirAccess.remove_absolute(lock)
		if not ck(lost,"real ordinary actor death, not turn limit; all defensive commands"):finish();return
		var hud=ui.stage.get_node("BattleHUD");var retry=hud.ftr.get_node_or_null("RetryCargoDeath")
		if not ck(retry!=null and retry.visible and FileAccess.get_sha256(SLOT)==prior_file and Move.status(disk().profile).cargo==15000 and not disk().profile.has(Drop.KEY),"write lock preserves actual cargo, offers actual retry without minted receipt"):finish();return
		if not ck(press(retry),"actual retry of same true defeat after lock removed"):finish();return
		var d=disk().profile;var record=Drop.pending(d)
		if not ck(record.size()==1 and record[0].battle_id==entry.battle_id and record[0].map=="bamboo" and record[0].domain=="202" and CargoCompare.same_data(record[0].cell,proof.cell) and Drop.cargo_units(record[0].cargo)==15000 and CargoCompare.same_data(record[0].cargo,original[Raw.KEY].cargo) and d[Raw.KEY].cargo.is_empty() and d.gold==original.gold and d.wins==original.wins,"actual death escrow precisely all original raw types, no currency/win change"):finish();return
		dd=record[0];var saved=FileAccess.get_sha256(SLOT);ui.refresh_battle()
		if not ck(FileAccess.get_sha256(SLOT)==saved and Drop.pending(disk().profile).size()==1,"refresh defeated screen cannot record again"):finish();return
		if not ck(press(hud.leave_btn) and ui.screen=="world","actual return original map after defeat without automatic pickup"):finish();return
	phase="pickup"
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	var until=Time.get_ticks_msec()+60000;var host_=ui.world_view.get_node_or_null("ExplorationHUD/CargoDropHost")
	while (host_==null or not host_.markers.has(1)) and Time.get_ticks_msec()<until:
		await process_frame;host_=ui.world_view.get_node_or_null("ExplorationHUD/CargoDropHost")
	if not ck(host_!=null and host_.markers.has(1) and host_.open_list_btn.visible and Move.status(ui.profile).cargo==0,"actual source-map lost cargo marker & explicit records list visible"):finish();return
	# Walk away normally first. Clicking the marker from a neighboring legal grid must only walk.
	var away=Vector2i(-1,-1)
	for delta in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
		var at=cell+delta
		if ui.world_view.is_reachable_cell(at) and [at.x,at.y]!=ui.world_view.state().portal:away=at;break
	if not ck(away.x>=0 and await go_cell(away),"actual normal move off source cargo grid"):finish();return
	if not ck(press(host_.markers[1]) and not host_.confirm.visible and Move.status(disk().profile).cargo==0,"distant marker only asks actual walk, no pickup"):finish();return
	for i in 1024:
		ui.world_view._process(.08)
		await process_frame
		if ui.world_view.state().steps_left==0:break
	var ui_policy="user://interaction_policy.local.json";var pfile=FileAccess.open(ui_policy,FileAccess.WRITE);pfile.store_string('{"confirm_ordinary":true}');pfile.close()
	if not ck(ui.world_view.state().cell==[cell.x,cell.y] and press(host_.markers[1]) and host_.confirm.visible,"actual foot reached dropped tile and explicit confirm appears"):finish();return
	var before=FileAccess.get_sha256(SLOT)
	host_.confirm.get_cancel_button().pressed.emit();host_.confirm.hide();await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==before and Drop.pending(disk().profile).size()==1,"real cancel leaves original ground cargo"):finish();return
	DirAccess.remove_absolute(ui_policy)
	if not ck(DirAccess.make_dir_absolute(lock)==OK and press(host_.markers[1]) and not host_.confirm.visible,"single direct pickup under isolated lock"):finish();return
	DirAccess.remove_absolute(lock);await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==before and Move.status(disk().profile).cargo==0 and Drop.pending(disk().profile).size()==1,"actual pickup write denial leaves ground cargo and empty vehicle"):finish();return
	if not ck(press(host_.markers[1]) and not host_.confirm.visible,"one actual retry after lock release"):finish();return
	await process_frame
	var final=disk().profile;var ledger=Drop.inspect(final)
	if not ck(Drop.pending(final).is_empty() and ledger.entries.size()==1 and ledger.entries[0].state=="picked" and ledger.entries[0].pickup_uid==entry.vehicle_uid and CargoCompare.same_data(final[Raw.KEY].cargo,original[Raw.KEY].cargo) and CargoCompare.same_data(final.inventory,original.inventory) and final.gold==original.gold and final.wins==original.wins,"actual complete original cargo returned same real cart, original items and money; picked once"):finish();return
	var finalsha=FileAccess.get_sha256(SLOT);host_.request(1)
	if not ck(FileAccess.get_sha256(SLOT)==finalsha,"already-picked real receipt no repeat"):finish();return
	result_evidence={"resumed_from_actual_death":resume,"actual_death":dd,"actual_pickup":ledger.entries[0],"original_slot_unchanged":FileAccess.get_sha256(seed)==hash,"original_total":15000,"final_cargo":final[Raw.KEY].cargo,"test_field_percent":150,"actual_results":ui.profile.wins}
	ck(FileAccess.get_sha256(seed)==hash,"original real cargo seed unchanged")
	phase="complete";finish()
