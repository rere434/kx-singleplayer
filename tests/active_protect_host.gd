extends "res://tests/school_healing_ranks_host.gd"
const P=preload("res://game/active_protect.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ACTIVE_PROTECT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func rk(ctrl=false):
	var e=InputEventKey.new();e.keycode=KEY_T;e.alt_pressed=true;e.ctrl_pressed=ctrl;e.pressed=true;return e
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-active-protect-play-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"disposable copy of an actual slot"):done();return
	var baseline=disk().profile;var prev=int(baseline.wins);var gold=int(baseline.gold)
	if not ck(baseline.created_role.name=="御剑精修" and prev==4 and baseline.pets.has("starter"),"actual named Shushan and starter, four prior victories"):done();return
	if not ck(await start_host() and ui.screen=="world","source-certified formal game and map"):done();return
	ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty() and not ui.field_previous.is_empty(),"actual ordinary non-trial field encounter, no virtual roster"):done();return
	var s=ui.sim;var hud=ui.stage.get_node("BattleHUD")
	var layout_deadline=Time.get_ticks_msec()+8000
	while (ui.stage.size.x<200 or ui.stage.size.y<120) and Time.get_ticks_msec()<layout_deadline:await process_frame
	await process_frame;await process_frame;ui.auto_t.stop()
	if not ck(await drive_to("hero1") and s.units.has("pet1") and P.targets(s).has("pet1") and not P.targets(s).has("hero1") and not P.targets(s).has("enemy1"),"actual hero can order living companion only"):done();return
	var keeper=s.units.hero1;var ward=s.units.pet1;var identity=str(ward.source_pet_id);var born_uid=str(baseline.pets.get(identity,{}).get("birth6",{}).get("uid",""));var sha=FileAccess.get_sha256(SLOT)
	if not ck(click("辅助") and hud.menu.find_child("ProtectAlly",true,false)!=null,"actual assistant panel contains protect command"):done();return
	var q=hud.menu.find_child("ProtectAlly",true,false)
	if not ck(not born_uid.is_empty() and q.get_meta("source_stem","")=="safeguard" and q.get_meta("source_dimensions",Vector2.ZERO)==Vector2(69,27) and hud.source_protect_hotkey,"actual local 69×27 core image plus source ALT,T"):done();return
	q.pressed.emit()
	if not ck(hud.chosen==P.ID and s.actor=="hero1" and s.protect_orders.is_empty(),"button aims only"):done();return
	hud.cancel_command()
	if not ck(s.protect_offer.is_empty() and s.protect_orders.is_empty(),"cancel forgets offer without turn or mutation"):done();return
	hud._unhandled_key_input(rk(true))
	if not ck(hud.chosen!=P.ID,"Alt Ctrl T is not Alt T"):done();return
	hud._unhandled_key_input(rk())
	if not ck(hud.chosen==P.ID and hud.modes=="aim" and P.targets(s).has("pet1"),"real ALT T selects targets, no effect yet"):done();return
	var uhp=int(keeper.hp);var php=int(ward.hp);var mp=int(keeper.mp)
	var at_pet=ui.stage._chest("pet1")
	evidence={"actor_at_offer":s.actor,"choice":hud.chosen,"stage_size":str(ui.stage.size),"point":str(at_pet),"hovered":ui.stage._target_at(at_pet),"legals":ui.stage.legal.duplicate(),"sim_targets":s.targets(P.ID),"aim_index":ui.action_list.selected,"current_action":str(ui.action_list.get_item_metadata(ui.action_list.selected)) if ui.action_list.selected>=0 else "","before_source_guard":keeper.guard,"before_mp":mp}
	if not ck(ui.stage._target_at(at_pet)=="pet1" and ui.stage.size.x>200 and ui.stage.size.y>120,"laid-out real viewport finds exact expected model at its chest"):done();return
	var click_pet=InputEventMouseButton.new();click_pet.pressed=true;click_pet.button_index=MOUSE_BUTTON_LEFT;click_pet.position=ui.stage._chest("pet1");ui.stage._gui_input(click_pet);ui.auto_t.stop()
	evidence.merge({"actor_after":s.actor,"order_keys":s.protect_orders.keys(),"offer_keys":s.protect_offer.keys(),"phase":hud.modes,"mp_after":keeper.mp,"personal_defend":keeper.guard,"same_save":FileAccess.get_sha256(SLOT)==sha,"last_message":s.last_message,"same_target":s.protect_orders.has("hero1") and is_same(s.protect_orders.hero1.to,ward)},true)
	if not ck(s.protect_orders.has("hero1") and is_same(s.protect_orders.hero1.to,ward) and s.actor!="hero1" and int(keeper.mp)==mp and not keeper.guard and FileAccess.get_sha256(SLOT)==sha,"one selected actual UID; guard turn commits no free mana/heal or extra save"):done();return
	while s.result=="" and not str(s.actor).begins_with("enemy"):
		if not await wait_act() or s.actor=="hero1":failures.append("could not reach actual enemy before protection expired");done();return
		ui.handle_turn(s.act("defend",s.actor));ui.auto_t.stop()
	if not ck(await wait_act() and s.targets("attack").has("pet1"),"real enemy has a legal ordinary attack against guarded ally"):done();return
	# Controlled enemy decision uses the normal command; no HP/rank/turn mutation or synthetic damage.
	var enemy=s.actor;var r=s.act("attack","pet1");var impact=[];var kept=[]
	for ev in r.events:
		if ev.kind=="damage" and ev.actor==enemy and ev.skill=="attack":impact.append(ev)
		if ev.kind=="active_interpose":kept.append(ev)
	if not ck(r.ok and impact.size()==1 and kept.size()==1 and impact[0].target=="hero1" and impact[0].get("intended_target")=="pet1" and impact[0].amount>0 and int(ward.hp)==php and int(keeper.hp)==uhp-int(impact[0].amount),"normal strike applies exactly once to defender, not ward or both"):done();return
	if not ck(not s.protect_orders.has("hero1") and not r.events.any(func(e):return e.kind=="native_cover"),"one order spent; no extra native diversion on the same hit"):done();return
	var after_hit_hp=int(ward.hp);ui.handle_turn(r);ui.auto_t.stop();var rid=s.battle_id;var dmg=int(impact[0].amount)
	var time_cap=Time.get_ticks_msec()+150000;var acted=0
	while s.result=="" and Time.get_ticks_msec()<time_cap and acted<240:
		if not await wait_act():break
		var q2=s.auto_step()
		if not q2.ok:break
		ui.handle_turn(q2);ui.auto_t.stop();acted+=1
	var after=disk().profile
	if not ck(s.result=="win" and int(after.wins)==prev+1 and int(after.gold)>gold and after.claimed.count(rid)==1 and after.pets.has(identity),"same ordinary encounter settles once; real participant still exists in disk slot"):done();return
	evidence={"battle_id":rid,"from":enemy,"ward":identity,"birth_uid":born_uid,"warden":"hero1","ward_hp_before_after":[php,after_hit_hp],"actual_damage":dmg,"wins":[prev,int(after.wins)],"gold":[gold,int(after.gold)],"source_texture":"safeguardnormal.dds"};done()
