extends "res://tests/spirit_shop_host.gd"
const Practice=preload("res://game/online_practice.gd")
const Star="2001142"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PRACTICE_HOST "+JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func host():
	return ui.world_view.find_child("OnlinePracticeHost",true,false) if ui.screen=="world" and is_instance_valid(ui.world_view) else null
func points()->int:
	return int(disk().profile.get(Practice.KEY,{}).get("points",0))
func wait_points(n:int)->bool:
	var end=Time.get_ticks_msec()+25000
	while points()<n and Time.get_ticks_msec()<end:await process_frame
	return points()>=n
func bag_page():
	if not click("幻兽与装备") or not click("装备与战利品"):return null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):return node
	return null
func open_practice()->bool:
	if not click("在线练功"):return false
	return host()!=null and host().opened
func select_target(h,id:String)->bool:
	for i in h.target.item_count:
		if h.target.get_item_metadata(i)==id:h.target.select(i);return true
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-practice-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated formal role"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000})
	write_opt(Mall.LOCAL,{"chance_pct":100,"award":200,"daily_cap":200})
	write_opt(Practice.LOCAL,{"minute_seconds":1,"hero_permille":1000})
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var limit=Time.get_ticks_msec()+140000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<limit:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original startup and creation"):done();return
	var frm=form(ui.body);frm.school_buttons[6].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="练功真修";frm.name_input.text_changed.emit("练功真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.has(XP.KEY) and ui.profile.level==13,"actual new original interpreted experience curve, Lv13"):done();return
	if not ck(open_practice() and host().action.disabled and not ui.profile.has(Practice.KEY),"no blessing, no practice earned"):done();return
	await create_timer(2.1).timeout
	ck(points()==0 and not ui.profile.has(Practice.KEY),"no time accrues without real item")
	host().close()
	for j in range(6):
		if not ck(await earn(),"actual ordinary source-curve battle "+str(j+1)):done();return
	if not ck(ui.profile.level>=70 and Mall.ledger(disk().profile).balance==200 and click("灵石商店"),"actual level70+ and earned-only local mall balance"):done();return
	var pg=shop()
	if not ck(pg.model.goods[Star].route=="blessing" and pg.model.goods[Star].price==85 and pg.model.goods["2001143"].price==198 and pg.model.goods["2001100"].price==828 and pg.count_live()>=14 and pg.count_live()<=16,"three additional real source blessings with actual consumer"):done();return
	if not ck(buy(pg,Star) and buy(pg,Star) and disk().profile.inventory[Star]==2 and Mall.ledger(ui.profile).balance==30,"two actual star blessing purchases, no real money"):done();return
	pg.back_requested.emit()
	var bag=bag_page()
	if not ck(bag!=null and click("元婴"),"actual bag -> yuan tab"):done();return
	var y=null
	for node in ui.body.find_children("*","Control",true,false):
		if node.has_method("preview_points") and node.has_method("preview"):y=node;break
	if not ck(y!=null and not y.awaken.disabled,"real Lv70 qualifies native Yuan page"):done();return
	y.awaken.pressed.emit();y.confirm.confirmed.emit()
	if not ck(Yuan.status(disk().profile).get("exists",false) and click("返回人物"),"real independent Yuan condensed"):done();return
	bag=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):bag=node;break
	if not ck(bag!=null and Star in bag.owned,"two earned original items in backpack"):done();return
	bag.show_purchase(Star)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,bag.owned.find(Star)%40);await process_frame
	var ph=host()
	if not ck(ph!=null and ph.opened and ph.item==Star and not ph.accept.disabled,"actual original star right click opens confirmation"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close();ph.accept.pressed.emit()
	ck(not ui.profile.has(Practice.KEY) and disk().profile.inventory[Star]==2,"real atomic save failure no item consumed or state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	ph.accept.pressed.emit();await process_frame
	var activated=disk().profile
	if not ck(activated.inventory[Star]==1 and activated[Practice.KEY].end-activated[Practice.KEY].start==3*86400 and activated[Practice.KEY].points==0,"exact actual three day blessing, one item consumed"):done();return
	var model=Practice.new();model.prepare(ui.source)
	ck(not model.activate(activated,Star,Practice.Rest.now()).ok,"second same blessing cannot stack and spend")
	if not ck(await wait_points(30) and points()==30,"actual monotonic elapsed three test minutes, saved 30 points"):done();return
	var before=points();bag=bag_page()
	await create_timer(3.1).timeout
	ck(points()==before,"not in active game screen, 3 sec pause no points")
	if not ck(click("返回探索") and await wait_points(40),"actual return resumes real elapsed points"):done();return
	var state=disk().profile
	ui.free();ui=null;await process_frame;await create_timer(2.1).timeout
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);limit=Time.get_ticks_msec()+160000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<limit:await process_frame
	if not ck(ui.profile[Practice.KEY]==state[Practice.KEY] and points()==state[Practice.KEY].points,"cold startup does not credit offline time or startup scan"):done();return
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and await wait_points(100) and open_practice(),"actual resumed time reaches real100 and opens claim panel"):done();return
	ph=host();var original=disk().profile
	if not ck(not ph.action.disabled and select_target(ph,"hero"),"explicit single person target at 100"):done();return
	lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close();ph.action.pressed.emit()
	ck(disk().profile==original and points()==100,"failed actual write consumes neither points nor experience")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	var expected=XP.preview(original,"hero",int(original.level),int(original.xp),XP.threshold(original,"hero",int(original.level),int(ui.book.values.level_xp)),int(ui.book.values.level_xp),250)
	ph.action.pressed.emit();var after=disk().profile
	if not ck(points()==0 and expected.ok and after.level==expected.level and after.xp==expected.xp and after.wins==original.wins and after.gold==original.gold and after[Practice.KEY].claimed==1,"actual source-curve hero growth once, no fabricated victory or gold"):done();return
	ph.action.pressed.emit();ck(disk().profile[Practice.KEY].claimed==1,"same claim cannot replay at zero points")
	if not ck(await wait_points(100) and select_target(ph,"yuan"),"actual second100 and valid independent Yuan target"):done();return
	var old_y=Yuan.status(disk().profile).data
	ph.action.pressed.emit()
	var new_y=Yuan.status(disk().profile).data
	if not ck(points()==0 and int(new_y.xp)-int(old_y.xp)==10 and int(new_y.level)==int(old_y.level) and ui.profile.level==after.level and ui.profile.xp==after.xp,"second actual claim only yuan +10 from configured 100‰ basis"):done();return
	if not ck(await wait_points(100),"third actual100 points"):done();return
	var pet_id=""
	for key in ui.profile.pets:
		if ui.profile.pets[key].get("deployed",false) and ui.growth.initials.inspect(ui.profile.pets[key]).ok and ui.growth.adventure_pet_xp_status(ui.profile,ui.profile.pets[key]).eligible:pet_id=str(key);break
	var old_pet=disk().profile
	if pet_id!="":
		if not ck(select_target(ph,"pet:"+pet_id),"real original deployed pet selected"):done();return
		var pet=old_pet.pets[pet_id];var amount=ph.model.amount_for(XP.threshold(old_pet,"pet",int(pet.level),int(ui.book.values.pet_level_xp)),100)
		var wanted=Practice.Pet.preview(pet,amount,ui.book.values,old_pet)
		ph.action.pressed.emit()
		var changed=disk().profile
		if not ck(points()==0 and wanted.ok and changed.pets[pet_id].xp==wanted.xp and changed.pets[pet_id].level==wanted.level and changed.level==old_pet.level and changed.xp==old_pet.xp and changed[Practice.KEY].claimed==3,"actual one pet-only growth and no other XP"):done();return
	else:
		ck(not ph.model.claim(ui.profile,"pet:starter",Practice.Rest.now(),ui.growth).ok and points()==100,"pet level gate honored; no invented ineligible gain")
	var d=disk().profile
	evidence={"actual_wins":d.wins,"actual_hero_level":d.level,"hero_xp_curve":d[XP.KEY].denominator,"real_purchase_price":85,"remaining_spirit":Mall.ledger(d).balance,"blessing_days":3,"actual_claims":d[Practice.KEY].claimed,"points":d[Practice.KEY].points,"yuan_gain":new_y.xp-old_y.xp,"pet":pet_id,"native_panel":ph.native_bg,"offline_pause_verified":true}
	done()
