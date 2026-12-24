extends "res://tests/grocery_repair_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("ORDINARY_COUNTERS_HOST ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-ordinary-counter-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine inventory"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var e="150030";var w="121071";var p=disk().profile
	if not ck(int(p.wins)==35 and int(p.gold)==9026 and State.record(p,e).uid==14 and State.record(p,e).wear==10 and State.record(p,w).uid==2 and State.record(p,w).wear==10 and Pair.inspect(p).pieces["12"].wear==10,"unmodified real 35-win pieces, one displayed wear each"):finish();return
	if not ck(await start_host() and open_bag(),"connected to real source and existing player"):finish();return
	var checks=[["饰品铺 · 单机试营业","饰品铺","market",e],["防具商 · 鞋与腰带","防具商","armor",w],["服装商 · 门派衣服","服装商","robe",""]]
	var spent=0
	for v in checks:
		var lb=v[1];var id=str(v[3]);var snap=FileAccess.get_file_as_bytes(SLOT)
		if not ck(click(v[0]) and ui.screen==v[2],"open proper counter "+lb):finish();return
		var shop=null
		for n in ui.body.find_children("*","VBoxContainer",true,false):
			if n.has_signal("repair_requested"):shop=n;break
		if not ck(shop!=null and shop.system.loaded and shop.repair_counter_name()==lb,"native seller row, not a generic counter "+lb):finish();return
		var term=""
		if v[2]=="robe":
			shop.select_school(2);term=str(shop.chosen)
		if not ck(click("修理") and ui.screen==v[2] and is_instance_valid(shop.repair_view),"same host remains open "+lb):finish();return
		var rp=shop.repair_view;var retired=rp.persist_profile
		rp.request("buy");rp.request("special");ui.repair_page()
		if not ck(ui.screen==v[2] and rp.token==0 and not rp.ore_button.visible and not rp.special_button.visible and rp.counter_name==lb and FileAccess.get_file_as_bytes(SLOT)==snap,"special service disallowed, no charge, no screen escape "+lb):finish();return
		if id!="":
			if not ck(pick_worn(rp,id) and not rp.normal_button.disabled,"choose actual worn UID at "+lb):finish();return
			rp.normal_button.pressed.emit()
			if not ck(rp.system.pending.quote.cost==1 and snap==FileAccess.get_file_as_bytes(SLOT),"quote costs one, not charged at "+lb):finish();return
			rp.cancel.pressed.emit()
			if not ck(perform(rp,rp.normal_button) and State.record(disk().profile,id).wear==0 and int(disk().profile.gold)==9026-spent-1 and int(Pair.inspect(disk().profile).pieces["12"].wear)==10,"paid one silver, other UID untouched at "+lb):finish();return
			spent+=1
		else:
			if not ck(pick_worn(rp,e) and rp.normal_button.disabled and snap==FileAccess.get_file_as_bytes(SLOT),"fully repaired piece cannot be charged again at clothing counter"):finish();return
		if not ck(click("返回"+lb) and shop.repair_view==null and shop.back.is_visible_in_tree() and not retired.call(ui.profile).ok and ui.screen==v[2],"returns to SAME stock and stale writer cannot charge "+lb):finish();return
		if v[2]=="robe" and not ck(shop.school==2 and shop.chosen==term,"viewed school and item preserved"):finish();return
		shop.back.pressed.emit()
		if not ck(ui.screen=="equipment","return to correct inventory parent "+lb):finish();return
	if not ck(click("装备修理 · 耐久") and ui.screen=="repair","explicit backpack service is separately reachable"):finish();return
	var s=ui.body.find_child("RepairSmith",true,false)
	if not ck(is_instance_valid(s) and not s.ordinary_shop and s.special_button.visible and s.ore_button.visible and s.status.text.contains("本机代办") and int(disk().profile.gold)==9024 and click("返回人物背包") and click("返回探索"),"backpack specialist labelled, no accidental payment"):finish();return
	if not ck(await reload_host() and int(disk().profile.wins)==35 and int(disk().profile.gold)==9024 and State.record(disk().profile,e).wear==0 and State.record(disk().profile,w).wear==0 and Pair.inspect(disk().profile).pieces["12"].wear==10,"cold 35-win save retains exact wear of three UIDs"):finish();return
	measures={"portable_original_counters":["jewelry","armor","robe"],"silver_before":9026,"silver_after":9024,"ear_uid":14,"wrist_uid":2,"other_ear_uid":12,"other_wear":10,"wins":35,"visited_original_city":false};finish()
