extends "res://tests/local_home_host.gd"
## Single continuous real role; no fixture is written over the working slot.
const Office=preload("res://game/pet_offices.gd")
const App=preload("res://game/hatch_appraisal.gd")
const Family=preload("res://game/family_incubator.gd")
var src="";var digest="";var cook="";var bubu="";var cuid="";var buid="";var stage=""
func finish():
	if stage!="verified" and failures.is_empty():failures.append("host terminated before all stages completed")
	if is_instance_valid(ui):ui.free();ui=null
	print("OFFICER_HOME_CUSTODY_HOST ",JSON.stringify({"passed":passed,"stage":stage,"errors":failures,"path":ProjectSettings.globalize_path(SLOT),"actual":measures}));quit(0 if failures.is_empty() else 1)
func save_opt(path:String,values:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(values));f.close()
func use_seed()->bool:
	var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):src=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-officer-home-custody-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(src),"isolated real seed"):return false
	var old=JSON.parse_string(FileAccess.get_file_as_string(src)).profile;digest=FileAccess.get_sha256(src)
	var already=old.pets.duplicate();already.merge(old.get(House.KEY,{}).get("pets",{}))
	for key in already:
		var q=already[key];var b=q.get("birth6",{})
		if q.type_id=="200600" and b.get("acquired",{}).get("egg_item_id")=="10200600":cook=key;cuid=b.uid
		if q.type_id=="100300" and old[App.KEY].receipts.has(b.uid):bubu=key;buid=b.uid
	if not ck(old.wins==10 and cook!="" and bubu!="" and old[Family.KEY].slots.size()==8,"one verifiable earlier M65+ role: actual received chef, appraised Bubu and eight paid bays"):return false
	opts({"work_scale":100,"batch_units":2000,"respawn_seconds":10,"process_seconds":1,"permit_level":1})
	home_opts({"registration_level":1,"gold_divisor":100000,"build_time_divisor":144000})
	save_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	save_opt(preload("res://game/immortal_vessel.gd").LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(src));f.close();return true
func choose_any(list_,key:String)->bool:
	for i in list_.item_count:
		if list_.get_item_metadata(i)==key:list_.select(i);list_.item_selected.emit(i);return true
	return false
func appoint()->bool:
	if ui.profile.get(Office.KEY,{}).get("roles",{}).get("130",{}).get("uid")==cuid:return true
	if int(ui.profile.pets[cook].level)<25:
		if not ck(click("捕兽与出征"),"capture and care"):return false
		var q=view(ui.body,"taming_requested");q.select_tab(2);await process_frame
		if not ck(choose_any(q.pet_picker,cook) and not q.feed_button.disabled,"selected real born chef"):return false
		q.feed_button.pressed.emit();await process_frame;var feed=q.feed_popup;feed.ball_tab.pressed.emit();var cash=ui.profile.gold
		feed.ball_purchase.pressed.emit();feed.confirm.pressed.emit();feed.ball_feed.pressed.emit();feed.confirm.pressed.emit();await process_frame
		if not ck(ui.profile.pets[cook].level>=25 and ui.profile.pets[cook].birth6.uid==cuid and ui.profile.gold==cash-int(feed.service.cfg.ball_silver),"ordinary paid silver ball qualifies exact chef"):return false
		feed.close();await process_frame
		if not ck(click("返回探索"),"return to map"):return false
	if not ck(click("幻兽官职"),"appointment screen"):return false
	var pg=ui.body.find_child("PetOffices",true,false)
	if not ck(pg!=null and pg.role_buttons.has("130") and not pg.role_buttons["130"].disabled,"real officer #130 unlocked"):return false
	pg.role_buttons["130"].pressed.emit();await process_frame
	if not ck(pg.pick_buttons.has(cook),"actual candidate in native officer menu"):return false
	pg.pick_buttons[cook].pressed.emit();pg.confirm.pressed.emit();await process_frame
	return ck(ui.profile[Office.KEY].roles["130"].uid==cuid and click("返回地图"),"explicit real appointment; back to map")
func acquire_house()->bool:
	if ui.profile.get(House.KEY,{}).get("buildings",{}).get("400",0)>0:return true
	if not ui.profile.has(House.KEY):
		if not ui.profile.inventory.has(House.PERMIT):
			if not ck(choose_map("5topure05-01"),"real cave for timber and ore"):return false
			var g=await gather_host()
			if not ck(g!=null and g.loaded and await walk_to(g,true),"actual processor"):return false
			for b in [g.buy_pick,g.buy_axe,g.buy_cart]:
				if not b.disabled:b.pressed.emit()
			for key in ["121","200"]:
				if not ck(select_g(g,key) and await walk_to(g,false) and click("开始采集") and await wait_job(g),"real gathering "+key):return false
			if not ck(await walk_to(g,true) and click("加工车载原料") and await wait_job(g) and click("兑换小居建造令") and ui.profile.inventory.get(House.PERMIT,0)==1,"real 1000+1000 exchange -> permit"):return false
			g.close();await process_frame
		var h=await home_host()
		if not ck(h!=null and not h.register_btn.disabled,"house registration"):return false
		h.register_btn.pressed.emit();await process_frame;var confirm_=h.panel.get_node_or_null("HomeRegistrationConfirm")
		if not ck(confirm_!=null,"explicit registration confirm"):return false
		confirm_.confirmed.emit();await process_frame;h.close();await process_frame
	var k=await home_host()
	if not ck(k!=null and await construction(k,"400"),"paid and completed a true pet warehouse"):return false
	k.close();await process_frame;return true
func compare_from_house()->bool:
	if not ck(click("捕兽与出征") and click("孵化所"),"return to hatchery"):return false
	var q=view(ui.body,"taming_requested");var p=q.find_child("FamilyHatchOpen",true,false)
	if not ck(p!=null and not p.disabled,"original family window entry"):return false
	p.pressed.emit();await process_frame
	var w=p
	while w!=null and not ("family_popup" in w):w=w.get_parent()
	if not ck(w!=null and w.family_popup!=null,"real family panel"):return false
	var a=w.family_popup;a.find_child("OpenHatchAppraisal",true,false).pressed.emit();await process_frame
	var cmp=a.appraisal_window;cmp.set_area("home")
	if not ck(option(cmp.picker,buid) and cmp.area=="home" and cmp.service.subjects(ui.profile)[buid].where=="home","same appraised Bubu appears from warehouse not roster"):return false
	var known=cmp.service.record(ui.profile);var all=cmp.service.subjects(ui.profile);var selected=""
	for i in cmp.cells.item_count:
		var uid=cmp.cells.get_item_metadata(i)
		if App.known(known,all[uid]):cmp.cells.select(i);cmp.cells.item_selected.emit(i);selected=uid;break
	if not ck(selected!="" and selected!=buid and not cmp.compare_btn.disabled,"different real mature paid Bubu selected"):return false
	var before=FileAccess.get_sha256(SLOT)
	cmp.compare_btn.pressed.emit();var result=cmp.service.compare(ui.profile,buid,selected)
	if not ck(result.ok and result.rows.size()==6 and cmp.result.text.contains("初始生命") and FileAccess.get_sha256(SLOT)==before,"six displayed differences use real housed and real paid-egg UIDs, without charging or rewriting"):return false
	measures["comparison_uid"]=selected
	cmp.queue_free();await process_frame;a.queue_free();await process_frame;return click("返回探索")
func run():
	root.size=Vector2i(1280,800);stage="boot"
	if not use_seed() or not ck(await start_host(),"actual saved role boots"):finish();return
	stage="appointment"
	if not await appoint():finish();return
	print("CUSTODY appointment ",cook," ",cuid);stage="registration"
	if not await acquire_house():finish();return
	print("CUSTODY house ready");stage="custody"
	var k=await home_host();k.tabs.current_tab=2;await process_frame
	# For an explicit resume from a real test checkpoint, first use ordinary
	# withdrawal. Never fabricate the original reference or edit a source save.
	if ui.profile[House.KEY].pets.has(bubu):
		if not ck(option(k.pet_out_select,bubu) and not k.pet_out.disabled,"resume: actual earlier escrow in same role"):finish();return
		k.pet_out.pressed.emit();await process_frame
	var old=ui.profile.duplicate(true);var now=int(Time.get_unix_time_from_system())
	if not ck(option(k.pet_in_select,cook) and k.pet_in.disabled and k.pet_note.text.contains("先到幻兽官职") and not k.model.pet_transfer(ui.profile,cook,true,now,ui.growth.initials).ok,"in-office exact UID visibly and authoritatively refused with dismissal guidance"):finish();return
	var bad=old.duplicate(true);bad[Office.KEY].roles["130"].uid="different"
	if not ck(not k.model.pet_transfer(bad,bubu,true,now,ui.growth.initials).ok and not House.office_move_reason(bad,bubu,true).is_empty(),"a damaged real-record clone cannot move an unrelated pet; never persisted"):finish();return
	if not ck(option(k.pet_in_select,bubu) and not k.pet_in.disabled,"nonappointed reserve can still be selected"):finish();return
	k.pet_in.pressed.emit();await process_frame
	if not ck(not ui.profile.pets.has(bubu) and Trial.same_data(ui.profile[House.KEY].pets[bubu],old.pets[bubu]) and Trial.same_data(ui.profile[Office.KEY],old[Office.KEY]),"Bubu in escrow; officer remains original UID"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold with Bubu stored and officer still in roster"):finish();return
	stage="hatch comparison"
	if not await compare_from_house():finish();return
	k=await home_host();k.tabs.current_tab=2;await process_frame
	if not ck(option(k.pet_out_select,bubu) and not k.pet_out.disabled,"same stored Bubu withdraw available"):finish();return
	k.pet_out.pressed.emit();await process_frame;var final=disk().profile
	if not ck(Trial.same_data(final.pets[bubu],old.pets[bubu]) and not final[House.KEY].pets.has(bubu) and Trial.same_data(final[Office.KEY],old[Office.KEY]) and final.gold==old.gold and final[App.KEY]==old[App.KEY] and final[Family.KEY]==old[Family.KEY] and FileAccess.get_sha256(src)==digest,"returns same UID unchanged with no currency, ownership or appraisal duplication"):finish();return
	stage="verified";measures.merge({"appointed_uid":cuid,"stored_uid":buid,"gold":final.gold,"house_level":final[House.KEY].level,"pet_warehouse":final[House.KEY].buildings["400"]});finish()
