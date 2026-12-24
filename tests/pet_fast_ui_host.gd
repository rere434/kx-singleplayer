extends "res://tests/bag_pet_book_host.gd"
const Feed=preload("res://game/pet_feed.gd")
const Family=preload("res://game/family_incubator.gd")
const Person=preload("res://game/person_achievements.gd")
var mode=""
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_FAST_UI_HOST ",JSON.stringify({"mode":mode,"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func find_incubator(n):
	if n.has_method("open_family") and n.has_method("open_direct"):return n
	for ch in n.get_children():
		var r=find_incubator(ch);if r!=null:return r
	return null
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--ui-mode="):mode=x.trim_prefix("--ui-mode=")
	if not ck(home.get_file().begins_with("kx-pet-fast-"+mode+"-") and mode in ["food","eggs"] and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated real source already verified earned slot"):done();return
	var before=disk().profile
	if not ck(await start_host(),"real ordinary field, actual previous saved identity"):done();return
	if mode=="food":await food_run(before)
	else:await egg_run(before)
func food_run(a:Dictionary):
	var key="starter";var uid=a.pets[key].birth6.uid
	if not ck(a.inventory.get(Feed.ITEM)==1 and a.inventory.get(Feed.BALL)==1 and a.level>=20,"real existing unconsumed two foods, no purchase or new battle"):done();return
	var first_scene=ui.screen
	var event=InputEventKey.new();event.keycode=KEY_P;event.alt_pressed=true;event.shift_pressed=true;event.pressed=true;root.push_input(event,true);await process_frame;event.pressed=false;root.push_input(event,true);await process_frame
	if not ck(ui.screen==first_scene,"wrong modifiers do not turn the world into another menu"):done();return
	event=InputEventKey.new();event.keycode=KEY_P;event.alt_pressed=true;event.pressed=true;root.push_input(event,true);await process_frame;event.pressed=false;root.push_input(event,true);await process_frame
	if not ck(ui.screen=="capture","real verified original Alt+P opens actual roster directly"):done();return
	var pg=pgfind(ui.body);if pg!=null:pg._select_individual(key)
	if not ck(pg!=null and pg.tab_idx==2 and pg.picked_pet==key and click("喂食魔晶/球"),"actual selected individual opens original-type feeding UI"):done();return
	var w=pg.feed_popup
	if not ck(w!=null and w.visible and w.bound_uid==uid and not w.feed.disabled and not w.confirm.visible and w.pet_title.text.contains(uid.right(10)),"explicit visible same birth and no old confirmation buttons"):done();return
	var original=FileAccess.get_file_as_bytes(SLOT);var hit=await pointer(w,w.feed,MOUSE_BUTTON_LEFT,true)
	if not ck(hit and original==FileAccess.get_file_as_bytes(SLOT),"hover read-only; no hidden consumption"):done();return
	var q=w.service.check(ui.profile,key,"feed",Feed.ITEM);hit=await pointer(w,w.feed);await process_frame
	var first=disk().profile
	if not ck(hit and q.ok and not first.inventory.has(Feed.ITEM) and first.pets[key].xp==q.growth.xp and first.pets[key].level==q.growth.level and first.pets[key][Feed.KEY].total==int(q.daily.total)+1 and first.pets[key][Feed.KEY].crystals==int(q.daily.crystals)+1 and first.gold==a.gold and not w.confirm.visible,"one real visible feed Button callback fed held crystal, original daily and XP, no extra confirm/payment"):done();return
	w.confirm.pressed.emit()
	if not ck(disk().profile==first,"legacy confirm cannot repeat a direct action"):done();return
	w.choose(Feed.BALL);var next=w.service.check(ui.profile,key,"feed",Feed.BALL)
	hit=await pointer(w,w.ball_feed);await process_frame;var end=disk().profile
	if not ck(hit and next.ok and not end.inventory.has(Feed.BALL) and end.pets[key].xp==next.growth.xp and end.pets[key].level==next.growth.level and end.pets[key][Feed.KEY].total==int(next.daily.total)+1 and end.pets[key][Feed.KEY].crystals==next.daily.crystals,"one actual visible held ball callback, exact shared daily and XP"):done();return
	var unchanged=a.duplicate(true);unchanged.inventory=end.inventory;unchanged.pets[key]=end.pets[key]
	# An old profile predating the person-achievement observer may gain its
	# first *unclaimed* observation after either actual save. Its data must
	# have remained exactly the same from first feed to second; no payout.
	var passive_observer=false
	if not a.has(Person.KEY) and first.has(Person.KEY) and end.get(Person.KEY)==first[Person.KEY]:
		var observed=Person.ledger(end)
		passive_observer=not observed.is_empty() and observed.remainder==0 and Person.points(end)==0 and observed.records.values().all(func(r):return r.state=="ready" and r.claimed==0 and r.points==0 and r.xp==0)
		if passive_observer:unchanged[Person.KEY]=first[Person.KEY]
	evidence={"child_window_route":"visible_control_signal_headless_dummy_1x1","root_alt_p":"actual_viewport","uid":uid,"key":key,"before_daily":q.daily,"after_daily":end.pets[key][Feed.KEY],"crystal_xp":q.growth.earned,"ball_xp":next.growth.earned,"wins":end.wins,"gold":end.gold,"legacy_unclaimed_observer":passive_observer}
	if not ck(unchanged==end and end.pets[key].birth6==a.pets[key].birth6,"same real UID and unchanged player/wallet/wins/other pets, except verified new unclaimed legacy observation"):done();return
	done()
func egg_run(a:Dictionary):
	var slot="海洋系:0";var row=a[Family.KEY].slots[slot];var uid=row.pet.birth6.uid;var old_id=row.id;var sku="10100800"
	if not ck(a.inventory.get(sku)==2 and row.pet.name=="红刀" and row.due<=int(Time.get_unix_time_from_system()),"true prior held eggs and previously matured same slot"):done();return
	ui.capture_page(4);await process_frame
	var panel=find_incubator(ui.body)
	if not ck(panel!=null,"actual four-family entry panel"):done();return
	var until=Time.get_ticks_msec()+140000
	while not panel.loaded and Time.get_ticks_msec()<until:await process_frame
	if not ck(panel.loaded and click("四系批量孵化所"),"opened genuine family incubator"):done();return
	var w=panel.family_popup
	w.show_family("海洋系");await process_frame
	var before=FileAccess.get_file_as_bytes(SLOT);var cell=w.cells[0]
	if not ck(cell.text.contains("右键领取") and cell.binding_snapshot().uid==uid,"same old true mature cell, visible right-click instruction"):done();return
	# Left selects and reads only, preserving the user's opportunity to appraise.
	var hit=await pointer(w,cell);if not ck(hit and before==FileAccess.get_file_as_bytes(SLOT) and w.active_idx==0,"actual visible left-select callback selects, does not accidentally claim"):done();return
	# Two down dispatches in one real held press, then release. The shared viewport gate
	# and UID bind ensure only the original selected slot is claimed.
	var xy=cell.get_global_rect().get_center();hit=await pointer(w,cell,MOUSE_BUTTON_RIGHT,true)
	if not ck(hit,"verified mature cell real binding and tooltip before right-button callbacks"):done();return
	for down in [true,true,false]:
		var ev=InputEventMouseButton.new();ev.position=xy;ev.global_position=xy;ev.button_index=MOUSE_BUTTON_RIGHT;ev.button_mask=MOUSE_BUTTON_MASK_RIGHT if down else 0;ev.pressed=down;cell.dispatch_right(ev);await process_frame
	var first=disk().profile
	if not ck(first.pets.has(old_id) and first.pets[old_id].birth6==row.pet.birth6 and not first[Family.KEY].slots.has(slot) and first.pets.size()==a.pets.size()+1 and first.inventory.get(sku)==2 and Mall.ledger(first)==Mall.ledger(a),"one real linked right-button press callback releases exactly old received UID; duplicated press no extra item"):done();return
	for i in w.entry.item_count:
		if w.entry.get_item_metadata(i)==sku:w.entry.select(i);w.entry.item_selected.emit(i)
	w.quantity.value=2;await process_frame
	if not ck(w.preview_held.text.contains("2") and not w.preview_held.disabled and not w.confirm.visible,"existing two held eggs exact amount freely enter, no new purchase"):done();return
	hit=await pointer(w,w.preview_held);await process_frame;var end=disk().profile
	if not ck(hit and end[Family.KEY].slots.size()==2 and not end.inventory.has(sku) and end.pets[old_id]==first.pets[old_id] and end.pets.size()==first.pets.size() and end.gold==a.gold and Mall.ledger(end)==Mall.ledger(a) and end.wins==a.wins and w.quote.is_empty() and not w.confirm.visible,"one actual visible Button callback places both previously bought eggs, no duplicate payment or extra claimed pet"):done();return
	var ids=[];var uids=[]
	for j in end[Family.KEY].slots.values():ids.append(j.id);uids.append(j.pet.birth6.uid)
	if not ck(ids.size()==2 and ids[0]!=ids[1] and old_id not in ids and uid not in uids and uids[0]!=uids[1],"two independent new born records, original old UID unchanged"):done();return
	w.confirm.pressed.emit();w.take_bound({"family":"海洋系","slot":slot,"id":old_id,"uid":uid})
	if not ck(disk().profile==end,"stale same slot and old confirm cannot collect replacement or duplicate"):done();return
	evidence={"child_window_route":"visible_control_signal_and_bound_right_callback_headless_dummy_1x1","old_uid":uid,"old_id":old_id,"old_slot":slot,"new_ids":ids,"new_uids":uids,"gold":end.gold,"wins":end.wins,"wallet":Mall.ledger(end)};done()
