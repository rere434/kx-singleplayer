extends "res://tests/roster_bath_host.gd"
func finish():
	if phase!="complete" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("BATH_PRICES ",JSON.stringify({"passed":passed,"phase":phase,"evidence":evidence,"errors":failures,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func auto_win()->bool:
	if not click("自动 / 手动"):return false
	var deadline=Time.get_ticks_msec()+160000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		if not ui.battle_presentation_blocked():ui.auto_t.timeout.emit()
		await process_frame
	return ui.sim.result=="win"
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var cold=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		elif a.begins_with("--asset-root="):source_path=a.trim_prefix("--asset-root=")
		elif a=="--cold":cold=true
	var iso=h.get_file().begins_with("kx-bath-prices-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and ProjectSettings.globalize_path(SLOT)!=seed
	if not ck(iso and FileAccess.file_exists(seed),"isolated from the original actual old receipt"):finish();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var rec=old.get(Bathroom.RECEIPT,{})
	if not ck(rec.get("v")==1 and rec.get("paid")==10000 and old.wins>=1 and old.gold>=1 and rec.get("uids",[]).size()>=2,"requires an actual old full-rate transaction with carried individuals"):finish();return
	seed_sha=FileAccess.get_sha256(seed)
	if cold:
		var p=disk().profile;var q=Bathroom.last(p);var prices=p.get(Bathroom.JOURNAL,[])
		ck(q.ok and q.n==int(rec.n)+1 and prices.size()==2 and prices[0].map(func(n):return int(n))==[int(rec.n),10000,1,10000,rec.uids.size()] and prices[1].map(func(n):return int(n))==[int(rec.n)+1,10000,100,100,rec.uids.size()+1],"independent process: exact old fee and new confirmed fee, no refactoring of old purchases")
		ck(p.wins==old.wins+1 and p.gold==int(old.gold)+72-100 and p.pets.size()==old.pets.size()+1,"one true win, one new caught instance, one reduced-price purchase")
		for pet in p.pets.values():ck(Bathroom.row(pet).get("known",false) and pet[Bathroom.FIELD].batch==q.n,"all actual UIDs cleaned by same second receipt")
		phase="complete";finish();return
	if not ck(not FileAccess.file_exists(SLOT),"new test copy required"):finish();return
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	var started=await start_host();var last_=Bathroom.last(ui.profile);if not ck(started and JSON.stringify(last_.get("history"))==JSON.stringify([[int(rec.n),10000,1,10000,rec.uids.size()]]),"old receipt remains valid on launch, no migration write"):finish();return
	phase="win";if not ck(choose_map("southgate") and click("进入斗法") and await auto_win() and int(disk().profile.wins)==old.wins+1 and click("返回地图"),"earn next eligible capture through normal battle, no 1:1 refund"):finish();return
	if not ck(click("进入斗法") and await wait_for_owner(),"real next owner action"):finish();return
	var bridge=ui.stage.get_node("BattleHUD").wild_capture;bridge.sys.rng.seed=roll(bridge.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"visible source sea lion catch"):finish();return
	step_target("enemy1");var id=bridge.response.get("pet_id","")
	if not ck(id!="" and click("返回地图") and click("捕兽与出征"),"captured a new real individual; exit without doubling rewards"):finish();return
	var page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(click_access("放出") and disk().profile.pets[id].birth6.uid not in rec.uids and click("返回探索"),"new UID moved from actual cage, not another copy"):finish();return
	phase="payment";var w=dialog();if not ck(w!=null,"actual bathroom dialog"):finish();return
	var money=int(ui.profile.gold);var hash_=FileAccess.get_sha256(SLOT);policy('{"allow_offsite_test_counter":true}');w.refresh()
	if not ck(not w.api.quote(ui.profile,"offsite").ok and ui.profile.gold==money and Bathroom.config().original_coins_per_local_coin==1,"old override shape works; original 10000 costs 10000 by default, no free clean"):finish();return
	for value in ["0","10001","1.5","true","\"100\""]:
		policy('{"allow_offsite_test_counter":true,"original_coins_per_local_coin":'+value+'}');if not ck(Bathroom.config().is_empty() and not w.api.quote(ui.profile,"offsite").ok,"malformed local fee fails closed: "+value):finish();return
	policy('{"allow_offsite_test_counter":true,"original_coins_per_local_coin":99}');w.refresh();w.action.pressed.emit()
	if not ck(w.token>0 and w.body_text.text.contains("实付102普通币"),"10000/99 rounds UP in the visible confirmation"):finish();return
	policy('{"allow_offsite_test_counter":true,"original_coins_per_local_coin":100}');w.action.pressed.emit()
	if not ck(ui.profile.gold==money and FileAccess.get_sha256(SLOT)==hash_ and w.hint.text.contains("已变"),"changed quote cannot charge even at a cheaper new rate"):finish();return
	w.action.pressed.emit();if not ck(w.body_text.text.contains("实付100普通币"),"fresh price is explicit before the second confirmation"):finish();return
	w.action.pressed.emit();var p=disk().profile;var t=p.get(Bathroom.RECEIPT,{})
	if not ck(t.get("v")==2 and t.get("original")==10000 and t.get("divisor")==100 and t.get("paid")==100 and p.gold==money-100 and p[Bathroom.JOURNAL].size()==2 and Bathroom.last(p).ok,"old + new receipts; new source/price/actual deduction coincide"):finish();return
	var broken=p.duplicate(true);broken[Bathroom.JOURNAL][0][3]=9999;ck(not Bathroom.last(broken).ok,"corrupt earlier charge rejected")
	ck(FileAccess.get_sha256(seed)==seed_sha and ui.profile.pets[id].birth6.uid in t.uids,"old save untouched and new cleaned UID real")
	evidence={"old_paid":rec.paid,"old_balance":old.gold,"before_new":money,"new_paid":t.paid,"after":p.gold,"source":t.original,"rate":t.divisor,"wins":p.wins};phase="complete";finish()
