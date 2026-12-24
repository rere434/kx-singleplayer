extends "res://tests/bag_pet_book_host.gd"
const Care=preload("res://game/pet_care.gd")
const Person=preload("res://game/person_achievements.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_CARE_FAST_ACTUAL ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var key="hatched_1";var sku="1100016"
	if not ck(home.get_file().begins_with("kx-pet-care-fast-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated real prior adventurer and remaining actual pill"):done();return
	var a=disk().profile;var uid=a.pets[key].birth6.uid
	if not ck(a.inventory.get(sku)==1 and a.pets[key].loyalty==80 and a.gold==56 and a.wins==2 and await start_host(),"actual paid remaining original third loyalty pill; no purchase or battle"):done();return
	var event=InputEventKey.new();event.keycode=KEY_P;event.alt_pressed=true;event.pressed=true;root.push_input(event,true);await process_frame
	event.pressed=false;root.push_input(event,true);await process_frame
	var pg=pgfind(ui.body)
	if not ck(ui.screen=="capture" and pg!=null and pg.tab_idx==2,"actual verified Alt+P roster"):done();return
	pg._select_individual(key)
	if not ck(pg.picked_pet==key and click("照料本宠") and is_instance_valid(pg.care_popup),"actual selected owned identity and original care route"):done();return
	var w=pg.care_popup;var q=w.service.check(ui.profile,key,sku,"use")
	if not ck(w.visible and w.bound_uid==uid and w.badge.text.contains(uid.right(10)) and w.use[sku].text.contains("80→100") and w.approve.visible==false and q.ok and q.after==100,"visible exact explicit target and original expected clamped dose; no extra confirmation"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await pointer(w,w.use[sku],MOUSE_BUTTON_LEFT,true) and bytes==FileAccess.get_file_as_bytes(SLOT),"reading actual visible UI data does not consume"):done();return
	var hit=await pointer(w,w.use[sku]);await process_frame;await process_frame;var end=disk().profile
	if not ck(hit and not end.inventory.has(sku) and end.pets[key].loyalty==100 and end.pets[key].birth6==a.pets[key].birth6 and end.gold==a.gold and end.wins==a.wins,"one visible production callback consumes only previously bought original pill and exact loyalty"):done();return
	w.approve.pressed.emit();w.use[sku].pressed.emit();await process_frame
	if not ck(disk().profile==end,"old confirm and now max loyalty repeated callback do nothing"):done();return
	var expect=a.duplicate(true);expect.inventory.erase(sku);expect.pets[key].loyalty=100
	var passive=false
	if not a.has(Person.KEY) and end.has(Person.KEY):
		var l=Person.ledger(end)
		passive=not l.is_empty() and Person.points(end)==0 and l.remainder==0 and l.records.values().all(func(r):return r.state=="ready" and r.claimed==0 and r.points==0 and r.xp==0)
		if passive:expect[Person.KEY]=end[Person.KEY]
	evidence={"child_window_route":"visible_control_signal_headless_dummy_1x1","root_alt_p":"actual_viewport","uid":uid,"key":key,"stock":sku,"loyalty":[80,100],"gold":end.gold,"wins":end.wins,"legacy_unclaimed_observer":passive}
	if not ck(preload("res://quests/bamboo_trial/trial.gd").same_data(end,expect),"all other fields and true identity exact after numeric JSON normalization; only normal unclaimed legacy observer allowed"):done();return
	done()
