extends "res://tests/raw_collection_host.gd"
const M=preload("res://game/mineral_refining.gd")
const S=preload("res://game/durability_smith.gd")
const MineralCompare=preload("res://quests/bamboo_trial/trial.gd")
const State=preload("res://game/addition_state.gd")
var phase="boot";var evidence={}
func finish():
	if phase!="complete" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("MINERAL_REPAIR_HOST ",JSON.stringify({"passed":passed,"errors":failures,"phase":phase,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func press(b)->bool:
	if b==null or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func policy(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func select_gear(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=floori(float(i)/40.0);pg.refresh()
	return press(pg.cells[i%40]) and pg.chosen==id
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var source="";var extra="";var resume="--resume-refine" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--before="):seed=a.trim_prefix("--before=")
		elif a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-mineral-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT)==resume and FileAccess.file_exists(seed),"isolate prior actual broken gear slot"):finish();return
	var prior=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(seed);var original=State.record(prior,"121071")
	if not ck(prior.gold==9114 and prior.wins==34 and prior.equipment_slots.wrist=="121071" and original.uid==2 and original.wear==1350 and not prior.has(G.KEY) and not prior.has(M.KEY),"real previously earned worn UID2 +1 two gems and nimbus, no materials gifted"):finish();return
	if not resume:
		policy("user://connection.json",JSON.stringify({"root":source,"supplement":extra}))
		policy(M.OVER,'{"enabled":true,"repair_q5_chance":100}')
		var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	else:
		var saved=disk().profile
		if not ck(saved.gold==9104 and saved.wins==34 and State.record(saved,"121071")==original and M.credit(saved,"121")==500 and saved.inventory.get("4112100")==500 and not saved.inventory.has("4112140") and M.inspect(saved).ledger.events.size()==1 and saved.inventory.get("811010")==1 and saved.inventory.get("840010")==1,"resume only same prior actual paid tools and processed 500 mineral; no repeating acquisition"):finish();return
	if not ck(await start_host() and choose_map("bamboo"),"actual original complete bamboo map and old formal character"):finish();return
	var g=await gather_host();phase="mine"
	if not ck(g!=null and g.loaded and g.note.text.contains("本机练习") and await walk_to(g,true) and not g.refine_btn.disabled,"real map reach verified local processing spot, opt-in entry visible"):finish();return
	var jobms=ceili(g.model.duration("121",ui.profile)*1000);var batch=int(g.model.settings.batch_units)
	if not resume:
		var before=disk().profile;var pick_fee=g.model.fee("811010");var cart_fee=g.model.fee("840010")
		if not ck(press(g.buy_pick) and press(g.buy_cart) and disk().profile.gold==before.gold-pick_fee-cart_fee and disk().profile.inventory.get("811010")==1 and disk().profile.inventory.get("840010")==1,"real two original tool payments from earned silver"):finish();return
		if not ck(select_g(g,"121") and await walk_to(g,false) and press(g.work_btn) and g.task_ms==ceili(g.model.duration("121",ui.profile)*1000),"actual physical brass spot, unaccelerated job time"):finish();return
		jobms=g.task_ms
		if not ck(await wait_job(g) and int(g.model.ledger(disk().profile).cargo.get("121",0))==batch and not disk().profile.inventory.has("4112100"),"completed actual mining, cargo only not free product"):finish();return
		if not ck(await walk_to(g,true) and press(g.process_btn) and await wait_job(g),"actual stationary real time processing at separate spot"):finish();return
	var proc=disk().profile
	if not ck(g.model.cargo_total(g.model.ledger(proc))==0 and int(proc.inventory.get("4112100",0))==batch and M.credit(proc,"121")==batch and M.inspect(proc).ledger.events.size()==1,"actual processed raw quantity and one consumed-source receipt committed"):finish();return
	phase="refine"
	if not ck(press(g.refine_btn),"actual local processing UI entry"):finish();return
	var w=g.get_node_or_null("MineralRefiningWindow")
	if not ck(w!=null and w.service.rows.size()==18 and w.family=="121" and w.grade==5 and w.qty.value==1,"real original candidate material window"):finish();return
	var snapshot=FileAccess.get_sha256(SLOT)
	if not ck(press(w.request) and w.quote.unit==100 and w.quote.fee==5 and press(w.cancel_btn) and snapshot==FileAccess.get_sha256(SLOT),"quote actual material/fee then cancel preserves true goods"):finish();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.request) and DirAccess.make_dir_absolute(lock)==OK,"actual refinement write lock"):finish();return
	var tried=press(w.confirm);DirAccess.remove_absolute(lock)
	if not ck(tried and snapshot==FileAccess.get_sha256(SLOT) and w.quote.is_empty() and w.service.pending.is_empty(),"failed actual refinement write preserves ore and fee, invalid ticket cleared"):finish();return
	if not ck(press(w.refresh_btn),"actual visible refresh after lock removed"):finish();return
	if not ck(press(w.request) and press(w.confirm) and not press(w.confirm),"actual refine pays once"):finish();return
	var refined=disk().profile
	if not ck(int(refined.inventory["4112100"])==batch-100 and refined.inventory.get("4112140")==1 and refined.gold==proc.gold-5 and M.owned(refined,"4112140")==1 and M.credit(refined,"121")==batch-100,"actual exact Q5 output and raw/fee debit, no gold ore"):finish();return
	w.close();await process_frame;g.close();await process_frame
	phase="repair"
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("装备修理 · 耐久"),"actual existing repair desk, not simulated original NPC site"):finish();return
	var pg=ui.body.find_child("RepairSmith",true,false)
	if not ck(pg!=null and select_gear(pg,"121071") and pg.normal_button.disabled and pg.special_button.disabled and pg.ore_picker.item_count==2,"original good grade UID, old gold path intact, exact produced option"):finish();return
	var index=-1;for i in pg.ore_picker.item_count:
		if pg.ore_picker.get_item_metadata(i)=="4112140":index=i
	if index<0:finish();return
	pg.ore_picker.select(index);pg.ore_picker.item_selected.emit(index)
	if not ck(pg.selected_mineral=="4112140" and not pg.special_button.disabled and pg.normal_button.disabled,"explicit real brass material, normal repair remains closed"):finish();return
	snapshot=FileAccess.get_sha256(SLOT)
	if not ck(press(pg.special_button) and pg.system.pending.quote.mineral.id=="4112140" and pg.system.pending.quote.mineral.chance==100 and pg.system.pending.quote.ore_count==0 and press(pg.cancel) and snapshot==FileAccess.get_sha256(SLOT),"actual quoted test100 chance; cancel no fees"):finish();return
	if not ck(press(pg.special_button) and DirAccess.make_dir_absolute(lock)==OK,"actual special repair disk lock"):finish();return
	tried=press(pg.confirm);DirAccess.remove_absolute(lock)
	if not ck(tried and snapshot==FileAccess.get_sha256(SLOT) and State.record(ui.profile,"121071")==original,"actual disk refusal retains old broken piece and refined ore"):finish();return
	if not ck(press(pg.special_button) and press(pg.confirm) and not press(pg.confirm),"single actual special repair"):finish();return
	var final=disk().profile;var desired=original.duplicate(true);desired.wear=0
	if not ck(MineralCompare.same_data(State.record(final,"121071"),desired) and MineralCompare.same_data(final.equipment_slots,prior.equipment_slots) and not final.inventory.has("4112140") and M.owned(final,"4112140")==0 and int(M.inspect(final).used["4112140"])==1 and final.gold==refined.gold-int(S.settings().special_silver) and final.wins==prior.wins,"actual same UID2, enhancement gems nimbus unchanged, one source mineral+fee, no invented victory"):finish();return
	evidence={"resumed_from_actual_process":resume,"source_qty":batch,"job_ms":jobms,"input":100,"ore":"4112140","refine_fee":5,"repair_fee":int(S.settings().special_silver),"gold_before":prior.gold,"gold_after":final.gold,"actual_piece":State.record(final,"121071"),"actual_events":M.inspect(final).ledger.events,"test_chance":100}
	if not ck(click("返回人物背包") and click("返回探索"),"actual return to exploration"):finish();return
	phase="cold"
	if not ck(await reload_host() and MineralCompare.same_data(State.record(ui.profile,"121071"),desired) and MineralCompare.same_data(ui.profile.equipment_slots,prior.equipment_slots) and MineralCompare.same_data(M.inspect(ui.profile).ledger,M.inspect(final).ledger),"cold real role: wearable same item & receipts preserved"):finish();return
	if not ck(FileAccess.get_sha256(seed)==sha,"original true broken seed unmodified"):finish();return
	phase="complete";finish()
