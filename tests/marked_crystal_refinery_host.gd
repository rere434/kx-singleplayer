extends "res://tests/crystal_refinery_host.gd"
const Marker=preload("res://game/addition_state.gd")
const Forge=preload("res://game/addition_smith.gd")
const Holes=preload("res://game/socket_smith.gd")
const ID="110013"
func pay(s,op:String,id:String="",grade:int=-1)->bool:
	var q=s.quote(p,op,id,grade) if grade>0 else s.quote(p,op,id)
	if not q.ok:return ck(false,"route %s %s: %s"%[op,id,q.get("message","")])
	var paid=s.commit(p,q.token,write)
	return ck(paid.ok,"paid "+op+" "+id+" "+paid.message)
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1];var seed=Disk.read_json(args[2]);var a=Disk.write_first_slot(SLOT,seed.value)
	if not ck(a.ok,"isolated clone of true earned QA slot"):end_();return
	rev=a.sha256;p=Disk.unpack_slot(seed.value).profile
	if not ck(p.wins==35 and p.gold==9026 and p.inventory["110010"]==35 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base) and b.load_sockets(base) and births.open(base).ok,"real private equipment proof tables and authentic seed"):end_();return
	var m=Model.new();m.load_facts(orig)
	if not ck(m.records.get("1009",{}).get("cell")==[271,235],"actual NPC1009 source"):end_();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth") and w.state().external,"isolated test terrain, not original city"):end_();return
	w.add_child(h);h.setup(w,p,base,write,b)
	if not ck(w.navigate_source_quest("1000","1009",Vector2i(5,2)),"reach native host in fixture"):end_();return
	for t in 180:w._process(.1)
	if not ck(w.request_source_quest() and h.current.id=="1009","actual nearby NPC opens"):end_();return
	h.shop.pressed.emit();native=h.page;var sys=native.system;var pet_before=p.pets.starter.duplicate(true)
	var old_marks=Marker.inspect(p).duplicate(true);var old_pairs=p.local_paired_jewelry_v1.duplicate(true);var uid=int(old_marks.next)
	var quality=Q.new();quality.setup(b.quality_source,b.socket_source)
	for grade in range(3):
		if not pay(quality,"buy") or not pay(quality,"mend",str(110010+grade)):end_();return
	var forge=Forge.new();forge.setup(base,b.addition_source)
	# 9 × 20 points crosses the original 20,40,120 thresholds with no remainder.
	for i in range(9):
		if not pay(forge,"buy","",1) or not pay(forge,"open","",1) or not pay(forge,"add",ID,1):end_();return
	var holes=Holes.new();holes.setup(base,b.socket_source)
	if not pay(holes,"buy_drill") or not pay(holes,"open",ID):end_();return
	if not ck(p.gold==8418 and Marker.record(p,ID).uid==uid and Marker.record(p,ID).rank==3 and Marker.record(p,ID).points==0 and Marker.record(p,ID).socket.gem=="" and p.inventory[ID]==1,"real pristine grade3 / original +3 / empty first hole; silver 9026-162-396-50"):end_();return
	native.refresh()
	if not ck(not native.advanced.button_pressed and ID not in native.ids and not sys.preview(p,ID).ok,"not selectable by ordinary path or on default opening"):end_();return
	native.advanced.button_pressed=true
	if not ck(native.selected=="" and native.check_btn.disabled and native.commit_btn.disabled and native.ids==[ID],"manual opt-in still no selection or consent; excludes other bound/filled/worn items"):end_();return
	native.items.item_selected.emit(1);native.check_btn.pressed.emit()
	if not ck(native.token>0 and native.system.pending.enhancement=={"uid":uid,"holes":1,"rank":3} and native.system.pending.energy==3300 and native.describe.text.contains("实物#") and native.describe.text.contains("不返还"),"named UID before irreversible prompt, 1800+300+1200"):end_();return
	var before=p.duplicate(true);var first=native.token;native.advanced.button_pressed=false
	if not ck(not sys.commit(p,first,write).ok and p==before and native.token==0,"switching back cancels protected offer before write"):end_();return
	for shape in ["same_stack","equipped","other_uid","fractional","filled","double","locked","worn","storage","bound","rank8"]:
		var v=p.duplicate(true);var mark=v[Marker.KEY].pieces[ID];var probe=uid
		match shape:
			"same_stack":v.inventory[ID]=2
			"equipped":v.equipment_slots.wrist=ID
			"other_uid":probe+=1
			"fractional":mark.points=1
			"filled":mark.socket.gem="8001019"
			"double":mark.socket.holes=2;mark.socket.spirit=24000;mark.socket.gem2="8001019"
			"locked":v.item_locks={ID:true}
			"worn":mark.wear=10
			"storage":v.singleplayer_home={"items":{ID:1}}
			"bound":mark.binding={"schema":1,"bound_at":1000,"request_at":0,"release_at":0}
			"rank8":mark.rank=8
		if not ck(not sys.preview(v,ID,probe).ok and p==before,"decline contested UID / unsupported tag: "+shape):end_();return
	native.advanced.button_pressed=true;native.items.item_selected.emit(1);native.check_btn.pressed.emit()
	rejected=true;native.commit_btn.pressed.emit();rejected=false
	if not ck(before==p and not p.inventory.has(Batch.ITEM),"declined persistence leaves # and all enhancements untouched"):end_();return
	native.check_btn.pressed.emit();var confirmed=native.token;native.commit_btn.pressed.emit()
	var l=Batch.inspect(p);var old=Marker.inspect(p)
	if not ck(l.get("pieces",{}).get("1",{}).get("energy")==3300 and l.pieces["1"].enhancement=={"uid":uid,"rank":3,"holes":1} and old.pieces==old_marks.pieces and int(old.next)==uid+1 and not p.inventory.has(ID) and p.local_paired_jewelry_v1==old_pairs and p.gold==8418 and not sys.commit(p,confirmed,write).ok,"remove exactly identified gear, preserve counter/both old inventories; one receipt; no refund/replay"):end_();return
	h.close();var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(cold.ok and cold.profile.inventory[Batch.ITEM]==1 and Batch.inspect(cold.profile).pieces["1"].enhancement.uid==uid,"true disk reload checks ID, serial, source-row fingerprint"):end_();return
	p=cold.profile;var collision=p.duplicate(true);collision[Batch.KEY].pieces["1"].enhancement.uid=14
	var inflated=p.duplicate(true);inflated[Batch.KEY].pieces["1"].energy=18000
	if not ck(Batch.inspect(collision).is_empty() and Batch.inspect(inflated).is_empty(),"live equipped UID or edited amount cannot be fed"):end_();return
	food=FoodWindow.new();root.add_child(food);food.open(p,"starter",base,b.values,births,write,null);await process_frame;food.distill_tab.pressed.emit();food.crystal_list.item_selected.emit(0);food.distill_serve.pressed.emit()
	if not ck(food.pending.get("pet_uid")==pet_before.birth6.uid and food.pending.get("growth",{}).get("earned")==220 and food.pending.origin.enhancement.uid==uid,"real feeding window previews original 3300 and local 220XP to same pet"):end_();return
	food.confirm.pressed.emit();cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var pet=cold.profile.pets.starter
	if not ck(cold.ok and not cold.profile.inventory.has(Batch.ITEM) and Batch.inspect(cold.profile).pieces.is_empty() and Marker.inspect(cold.profile).pieces==old_marks.pieces and pet.birth6.uid==pet_before.birth6.uid and pet[Feed.KEY].total==1 and int(pet.level)*int(b.values.pet_level_xp)+int(pet.xp)==int(pet_before.level)*int(b.values.pet_level_xp)+int(pet_before.xp)+220 and cold.profile.gold==8418,"one removal/one daily use, cold growth +220, prior unrelated marks intact"):end_();return
	end_()
