extends SceneTree
## Actual W/F source routing on authored checker city + two genuine prior
## character copies. No full game host and no original player-file writes.
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const Host=preload("res://app/quest_journal_host.gd")
const Flow=preload("res://quests/newplayer/warehouse.gd")
const Keeper=preload("res://game/city_pet_keeper.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Page=preload("res://app/city_pet_keeper_page.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Policy=preload("res://app/interaction_policy.gd")
var source=""
var w
var host
var page
var profile={}
var slot=""
var file_sha=""
var failed_writer=false
var writes=0
var checks=0
var errors=[]
var old_silver_sha=""
var old_pet_sha=""
var source_role=""
var source_pet=""
func _initialize():call_deferred("run")
func ck(v:bool,msg:String)->bool:
	checks+=1
	if v:print("WAREHOUSE_UI_OK ",msg)
	else:errors.append(msg);printerr("WAREHOUSE_UI_FAIL ",msg)
	return v
func finish():
	print("WAREHOUSE_UI_ONE_STEP ",JSON.stringify({"checks":checks,"errors":errors,"isolated_copy_writes":writes,"original_player_writes":0,"terrain":"authored checker city; actual original source rows"}))
	if is_instance_valid(w):w.free()
	quit(0 if errors.is_empty() else 1)
func copy_slot(old:String,key:String)->Dictionary:
	slot="user://"+key+".json"
	if FileAccess.file_exists(slot):return {}
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(old));f.close()
	file_sha=FileAccess.get_sha256(slot)
	return Disk.unpack_slot(Disk.read_json(slot).value).profile
func writer(c:Dictionary)->Dictionary:
	if failed_writer:return {"ok":false}
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(c,w.save_state(),"5670"),file_sha)
	if r.ok:writes+=1;file_sha=r.sha256
	else:print("QA_WRITER_REJECT ",r)
	return r
func saved()->Dictionary:return Disk.unpack_slot(Disk.read_json(slot).value).profile
func walk()->bool:
	for i in 12000:
		if w.state().steps_left==0:break
		w._process(.07)
	return w.state().steps_left==0
func silver_route(a)->bool:
	a.render()
	if a.nav.disabled:return false
	a.nav.pressed.emit()
	if not walk():return false
	w.request_source_quest()
	return host.page.visible and a.spoken and not a.confirm.disabled
func at_pet()->void:
	if not Keeper.at_npc(w.state(),w.can_talk_source_quest(false)):return
	var birth=Birth.new()
	if not birth.open(source,"").ok:return
	page=Page.new();w.add_child(page);page.setup(profile,source,birth,"npc",w.state(),true,func(c):
		if not Keeper.at_npc(w.state(),w.can_talk_source_quest(false)):return {"ok":false}
		return writer(c))
func pet_route()->bool:
	w._ensure_poi_dialog()
	w._poi_dialog.db.load_local(source);w._poi_dialog._root=source;w._poi_dialog._loaded=true
	for r in w._poi_dialog.db.cards(w,"1000"):
		if r.kind!="原NPC图标" or r.get("npc_id")!="1670" or r.cell!=[301,235] or not r.reachable:continue
		var c=Vector2i(301,235)
		if not w.move_to_cell(c):return false
		w._apply_poi("1000",c,str(r.label),"1670")
		if not walk():return false
		w.source_quest_requested.connect(func(d,id,pos):
			if d=="1000" and id=="1670" and pos==c:at_pet())
		w.request_source_quest()
		return is_instance_valid(page) and page.api.access("npc")
	return false
func run():
	var a={};for x in OS.get_cmdline_user_args():a[x.get_slice("=",0)]=x.get_slice("=",1)
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-warehouse-ui-proof-") or a.get("--fixture")!=home+"/authored-source" or not a.has("--silver") or not a.has("--pets"):quit(3);return
	source=a["--fixture"];source_role=a["--silver"];source_pet=a["--pets"]
	old_silver_sha=FileAccess.get_sha256(source_role);old_pet_sha=FileAccess.get_sha256(source_pet)
	profile=copy_slot(source_role,"slot-01");var old=profile.duplicate(true)
	if not ck(not old.is_empty() and not old.has(Flow.KEY) and int(old.level)>=1 and int(old.level)<=50 and int(old.gold)>=20,"genuine prior silver role, original source read-only"):finish();return
	w=W.new();w.size=Vector2(1100,700);w.set_avatar_enabled(false);root.add_child(w)
	if not ck(w.setup(source,"centercity03") and w._install_map("centercity03",Vector2i(350,234),"1000"),"authored city geometry with explicit original logical identity"):finish();return
	host=Host.new();w.add_child(host);host.setup(source,profile,w);w.source_quest_requested.connect(host.show_newplayer_here);host.open_newplayer()
	var a_=host.newplayer;var until=Time.get_ticks_msec()+90000
	while not a_.loaded and Time.get_ticks_msec()<until:await process_frame
	if not ck(a_.loaded and not a_.data.records.get("3807",{"read_only":true}).read_only,"actual original warehouse tutorial and source NPC identity usable on authored terrain"):finish();return
	var i=a_.order.find("3807");a_.page.listing.select(i);a_.page.listing.item_selected.emit(i);a_.mode.button_pressed=true;host.depot_writer=writer
	if not ck(silver_route(a_),"actual walking to original 圣衣娘娘, F at site"):print(w.state());finish();return
	a_.confirm.pressed.emit()
	if not ck(Flow.phase(profile,a_.current())==1 and silver_route(a_),"actual first visit, then walk to exact warehouse NPC F"):print(w.state());finish();return
	a_.confirm.pressed.emit()
	if not ck(Flow.phase(profile,a_.current())==2 and profile.gold==old.gold and writes==2,"two real receipt writes, no original tutorial rewards"):finish();return
	a_.confirm.pressed.emit();var f=a_.depot
	if not ck(f.bank.visible and not f.confirm.visible,"original silver bank opened; default explicit amount buttons, no extra modal"):finish();return
	f.amount.text="12";failed_writer=true;f.deposit_btn.pressed.emit();failed_writer=false
	if not ck(profile.gold==old.gold and profile[Flow.KEY].silver==0 and writes==2,"actual single amount press failed writer, both balances and revision unchanged"):finish();return
	f.amount.text="12";f.deposit_btn.pressed.emit();f.deposit_btn.pressed.emit();f.transfer()
	if not ck(writes==3 and int(profile.gold)==int(old.gold)-12 and profile[Flow.KEY].silver==12 and f.amount.text=="" and not f.confirm.visible,"one amount deposit, double click and stale confirm do not repeat"):finish();return
	f.amount.text="13";f.withdraw_btn.pressed.emit()
	if not ck(writes==3 and profile[Flow.KEY].silver==12,"invalid overdraft leaves real balance"):finish();return
	f.amount.text="12";f.withdraw_btn.pressed.emit()
	if not ck(writes==4 and int(saved().gold)==int(old.gold) and saved()[Flow.KEY].silver==0 and saved()[Flow.KEY].rev==2 and saved().wins==old.wins and saved().xp==old.xp,"withdraw one exact reversible amount, cold original wallet restored"):finish();return
	f.close();host.page.hide();w.free();w=null;host=null
	# Independent genuine roster, real original source, authored city visit.
	profile=copy_slot(source_pet,"slot-02");old=profile.duplicate(true)
	var x="hatched_10";var y="hatched_11";var z="hatched_12"
	if not ck(profile.pets.has(x) and profile.pets.has(y) and profile.pets.has(z) and Keeper.storage(profile).pets.is_empty(),"genuine earned prior pets, no made-up individual"):finish();return
	w=W.new();w.size=Vector2(1100,700);w.set_avatar_enabled(false);root.add_child(w)
	if not ck(w.setup(source,"centercity03") and w._install_map("centercity03",Vector2i(298,235),"1000") and pet_route(),"actual authored-world route and F to exact original public pet keeper; not offsite test counter"):print(w.state());finish();return
	var original=page.store_buttons[x].binding_snapshot();var payload=page.store_buttons[x].detail_snapshot()
	ck(str(payload.rows[2].value)==str(old.pets[x].birth6.uid) and writes==4,"pet hover exact independent UID; no transaction or quote")
	failed_writer=true;page.store_buttons[x].pressed.emit();failed_writer=false
	if not ck(writes==4 and profile.pets.has(x) and Keeper.storage(profile).pets.is_empty(),"real one-click store on failed writer preserves exact pet"):finish();return
	page.store_buttons[x].pressed.emit();page.one(original)
	if not ck(writes==5 and not profile.pets.has(x) and Compare.same_data(Keeper.storage(profile).pets[x],old.pets[x]) and not page.confirm.visible,"single button and stale old binding: exact pet stored once without modal"):finish();return
	# Same actual UI event path, repeat uses newly rebuilt row; release gate
	# cannot trigger a second transfer.
	var b=page.take_buttons[x];var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=true
	var clicked=b.dispatch_right(event)
	page.store_buttons[x].dispatch_right(event)
	var release=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_RIGHT;release.pressed=false;page.store_buttons[x].dispatch_right(release)
	if not ck(clicked and writes==6 and Compare.same_data(profile.pets[x],old.pets[x]) and Keeper.storage(profile).pets.is_empty(),"right press/rebuild/repeat/release transfers only same UID once"):finish();return
	var a1=page.store_buttons[y].get_parent().get_child(0);var a2=page.store_buttons[z].get_parent().get_child(0)
	a1.button_pressed=true;a2.button_pressed=true
	page.batch.deposit.pressed.emit()
	if not ck(writes==7 and Keeper.storage(profile).pets.size()==2 and not profile.pets.has(y) and not profile.pets.has(z) and Compare.same_data(Keeper.storage(profile).pets[y],old.pets[y]) and not page.confirm.visible,"two explicit checkbox selections one actual batch CAS, preserves complete individuals"):finish();return
	a1=page.take_buttons[y].get_parent().get_child(0);a2=page.take_buttons[z].get_parent().get_child(0);a1.button_pressed=true;a2.button_pressed=true
	page.batch.withdraw.pressed.emit()
	var cold=saved()
	if not ck(writes==8 and Keeper.storage(cold).pets.is_empty() and Compare.same_data(cold.pets,old.pets) and Compare.same_data(cold.get("local_pet_offices",{}),old.get("local_pet_offices",{})) and Compare.same_data(cold.get("singleplayer_home",{}),old.get("singleplayer_home",{})) and cold.gold==old.gold,"one batch withdraw returns genuine exact pets and other custody/currencies unchanged cold"):finish();return
	ck(FileAccess.get_sha256(source_role)==old_silver_sha and FileAccess.get_sha256(source_pet)==old_pet_sha,"both previous actual role files SHA unchanged; QA copies only")
	finish()
