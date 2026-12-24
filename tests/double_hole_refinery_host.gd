extends "res://tests/marked_crystal_refinery_host.gd"
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1];var seed=Disk.read_json(args[2]);var a=Disk.write_first_slot(SLOT,seed.value)
	if not ck(a.ok,"slot copied before second earned journey"):end_();return
	rev=a.sha256;p=Disk.unpack_slot(seed.value).profile;var id="110011";var expected_uid=int(Marker.inspect(p).next)
	if not ck(p.wins==35 and p.gold==8418 and expected_uid==16 and p.inventory["110010"]==34 and not p.inventory.has(Batch.ITEM) and p.pets.starter[Feed.KEY].crystals==1 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_sockets(base) and births.open(base).ok,"actual post-3300 slot, no grant or reset"):end_();return
	var score=p.pets.starter.duplicate(true);var prior=Marker.inspect(p).pieces.duplicate(true);var pairs=p.local_paired_jewelry_v1.duplicate(true)
	var m=Model.new();m.load_facts(orig)
	if not ck(m.records.get("1009",{}).get("cell")==[271,235],"matched original operator"):end_();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth"),"small test-only city"):end_();return
	w.add_child(h);h.setup(w,p,base,write,b)
	if not ck(w.navigate_source_quest("1000","1009",Vector2i(5,2)),"physical test route"):end_();return
	for i in 180:w._process(.1)
	if not ck(w.request_source_quest() and h.current.id=="1009","native NPC reached"):end_();return
	h.shop.pressed.emit();native=h.page;var sys=native.system
	var improve=Q.new();improve.setup(b.quality_source,b.socket_source)
	if not pay(improve,"buy") or not pay(improve,"mend","110010"):end_();return
	var sockets=Holes.new();sockets.setup(base,b.socket_source)
	if not pay(sockets,"buy_drill") or not pay(sockets,"open",id) or not pay(sockets,"buy_drill2") or not pay(sockets,"open2",id):end_();return
	var actual=Marker.record(p,id)
	if not ck(actual.uid==16 and actual.rank==0 and actual.socket.holes==2 and actual.socket.gem=="" and actual.socket.gem2=="" and p.gold==8238 and not p.inventory.has(Marker.DRILL) and not p.inventory.has(Marker.DRILL2),"spend 54+50+76 silver to make one original two-empty-hole physical item"):end_();return
	native.refresh();native.advanced.button_pressed=true;var idx=native.ids.find(id)
	if not ck(idx>=0 and native.selected=="" and native.check_btn.disabled,"no implicit choice"):end_();return
	native.items.item_selected.emit(idx+1);native.check_btn.pressed.emit()
	if not ck(native.system.pending.energy==12100 and native.system.pending.enhancement=={"uid":16,"holes":2,"rank":0} and native.describe.text.contains("12000") and not native.describe.text.contains("2400"),"100 grade + 12000 for both holes once, display equals payout"):end_();return
	for mod in ["first","second","wear","uid"]:
		var c=p.duplicate(true);var r=c[Marker.KEY].pieces[id];var u=16
		match mod:
			"first":r.socket.gem="8001019"
			"second":r.socket.gem2="8001019"
			"wear":r.wear=10
			"uid":u=15
		if not ck(not sys.preview(c,id,u).ok,"protect "+mod):end_();return
	var oldtoken=native.token;var before=p.duplicate(true);rejected=true;native.commit_btn.pressed.emit();rejected=false
	if not ck(before==p and not sys.commit(p,oldtoken,write).ok,"write rejection preserves both paid holes; cannot replay rejected preview"):end_();return
	native.check_btn.pressed.emit();var tok=native.token;native.commit_btn.pressed.emit()
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(cold.ok and not cold.profile.inventory.has(id) and Batch.inspect(cold.profile).pieces["2"].energy==12100 and Batch.inspect(cold.profile).pieces["2"].enhancement.uid==16 and Marker.inspect(cold.profile).pieces==prior and cold.profile.local_paired_jewelry_v1==pairs and not sys.commit(p,tok,write).ok,"cold unique second crystal #2, exactly one physical #16 gone, others preserved"):end_();return
	h.close();p=cold.profile
	var bad=p.duplicate(true);bad[Batch.KEY].pieces["2"].energy=2500
	if not ck(Batch.inspect(bad).is_empty() and not sys.preview(p,"110014").ok and Batch.yield_for(1,8,2)==0,"illegal 2×1200/unknown top tier/rank8 do not mint"):end_();return
	food=FoodWindow.new();root.add_child(food);food.open(p,"starter",base,b.values,births,write,null);await process_frame
	food.distill_tab.pressed.emit();food.crystal_list.item_selected.emit(food.distill_ids.find("2"));food.distill_serve.pressed.emit()
	if not ck(food.pending.get("crystal_uid")=="2" and food.pending.pet_uid==score.birth6.uid and food.pending.growth.earned==806,"same pet 12100/15 floor = 806 local XP"):end_();return
	food.confirm.pressed.emit();cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var pet=cold.profile.pets.starter
	if not ck(cold.ok and not cold.profile.inventory.has(Batch.ITEM) and not cold.profile.inventory.has(id) and pet[Feed.KEY].crystals==2 and pet[Feed.KEY].total==2 and pet.birth6.uid==score.birth6.uid and int(pet.level)*int(b.values.pet_level_xp)+int(pet.xp)==int(score.level)*int(b.values.pet_level_xp)+int(score.xp)+806 and cold.profile.gold==8238 and Marker.inspect(cold.profile).pieces==prior,"second true daily feed and cold growth; no old-item or currency loss"):end_();return
	end_()
