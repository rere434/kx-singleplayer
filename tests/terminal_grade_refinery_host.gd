extends "res://tests/marked_crystal_refinery_host.gd"
const TopSource=preload("res://game/refinery_top_grade.gd")
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1];var seed=Disk.read_json(args[2]);var a=Disk.write_first_slot(SLOT,seed.value)
	if not ck(a.ok and base!=orig,"new QA copy and writable fixture is NOT original directory"):end_();return
	rev=a.sha256;p=Disk.unpack_slot(seed.value).profile
	if not ck(p.wins==35 and p.gold==9026 and not p.inventory.has("110014") and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and births.open(base).ok,"actual earned accessories, no top gear injected"):end_();return
	var id="110014";var score=p.pets.starter.duplicate(true);var old=Marker.inspect(p).duplicate(true);var who=int(old.next);var pairs=p.local_paired_jewelry_v1.duplicate(true)
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth"),"private fixture only"):end_();return
	w.add_child(h);h.setup(w,p,base,write,b)
	if not ck(w.navigate_source_quest("1000","1009",Vector2i(5,2)),"original clerk"):end_();return
	for i in 180:w._process(.1)
	if not ck(w.request_source_quest() and h.current.id=="1009","on-site NPC recognized"):end_();return
	h.shop.pressed.emit();native=h.page;var sys=native.system;var quality=Q.new();quality.setup(b.quality_source,b.socket_source)
	for grade in range(4):
		if not pay(quality,"buy") or not pay(quality,"mend",str(110010+grade)):end_();return
	var proof=sys.batch.top.stamp(base,id,true)
	if not ck(proof.length()==64 and sys.terminal(id,true) and p.inventory[id]==1 and int(p.gold)==8810 and Marker.record(p,id).is_empty(),"four original quality edges, reciprocal original grade=4 target, 15 correct original grade captions; price 216"):end_();return
	native.refresh()
	if not ck(id not in native.ids and not sys.preview(p,id).ok and sys.selection_uid(p,id)==who and Marker.inspect(p).next==who,"plain top NOT offered by default, proposed serial not yet allocated"):end_();return
	native.advanced.button_pressed=true;var i=native.ids.find(id)
	if not ck(i>=0 and native.selected=="" and native.check_btn.disabled,"must select the specific singleton"):end_();return
	native.items.item_selected.emit(i+1);native.check_btn.pressed.emit()
	if not ck(native.system.pending.energy==18000 and native.system.pending.new_uid and native.system.pending.top_grade_sha==proof and native.describe.text.contains("确认销毁") and native.describe.text.contains(str(who)),"visible confirmed original terminal quality + unique proposed serial + 18000, no raw slot inferred"):end_();return
	var before=p.duplicate(true)
	for variant in ["two_unmarked","worn","wrong_uid","foreign_vault"]:
		var v=p.duplicate(true);var u=who
		match variant:
			"two_unmarked":v.inventory[id]=2
			"worn":v.equipped=id
			"wrong_uid":u-=1
			"foreign_vault":v.singleplayer_home={"items":{id:1}}
		if not ck(not sys.preview(v,id,u).ok and p==before,"do not choose "+variant):end_();return
	var private_copy=p.duplicate(true);var isolated=sys.get_script().new();isolated.setup(base,b)
	var offer=isolated.quote(private_copy,id,who);private_copy.gold=int(private_copy.gold)-1
	if not ck(offer.ok and not isolated.commit(private_copy,offer.token,write).ok and p==before,"another action after top preview invalidates the whole quote, original save untouched"):end_();return
	# Only the TEMP fixture copied by the harness; never write to the original local resource tree.
	var fpath=base.path_join("ini/StrRes.ini");var b0=FileAccess.get_file_as_bytes(fpath);var bytes=b0.duplicate();var match_pos=needle_position(bytes,"\n10080=".to_ascii_buffer())
	if not ck(match_pos>=0,"one source label available for same-size corruption test"):end_();return
	bytes[match_pos+1]=88;var out=FileAccess.open(fpath,FileAccess.WRITE);out.store_buffer(bytes);out.close()
	var shadow=TopSource.new()
	if not ck(shadow.stamp(base,id,true)=="" and shadow.stamp(base,id,true)=="" and not sys.commit(p,native.token,write).ok and p==before,"one missing original label disables extraction even with both others present; no golden fallback"):end_();return
	out=FileAccess.open(fpath,FileAccess.WRITE);out.store_buffer(b0);out.close()
	native.system.setup(base,b);native.drop();native.refresh();i=native.ids.find(id);native.items.item_selected.emit(i+1);native.check_btn.pressed.emit()
	if not ck(native.token!=0,"restored exact source, reopened and explicitly selected again"):end_();return
	rejected=true;native.commit_btn.pressed.emit();rejected=false
	if not ck(p==before and Marker.inspect(p).next==who,"failed write does not reserve/retire a fresh UID"):end_();return
	native.check_btn.pressed.emit();var token=native.token;native.commit_btn.pressed.emit()
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var led=Batch.inspect(cold.profile);var post=Marker.inspect(cold.profile)
	print("TOP_RELOAD ",JSON.stringify({"crystals":led,"expected_proof":proof,"uid_next":post.get("next"),"prior_marks_unchanged":post.get("pieces")==old.pieces,"pair_reserve_unchanged":cold.profile.local_paired_jewelry_v1==pairs,"remaining_target":cold.profile.inventory.get(id,0)}))
	if not ck(cold.ok and led.pieces.get("1",{}).get("energy")==18000 and led.pieces["1"].top_grade_sha==proof and int(led.pieces["1"].enhancement.uid)==who and int(led.pieces["1"].enhancement.rank)==0 and int(led.pieces["1"].enhancement.holes)==0 and int(post.next)==who+1 and post.pieces==old.pieces and cold.profile.local_paired_jewelry_v1==pairs and not cold.profile.inventory.has(id) and not sys.commit(p,token,write).ok,"one cold receipt; sole gear consumed, one physical serial retired atomically"):end_();return
	h.close();p=cold.profile
	food=FoodWindow.new();root.add_child(food);food.open(p,"starter",base,b.values,births,write,null);await process_frame;food.distill_tab.pressed.emit();food.crystal_list.item_selected.emit(0)
	var altered=p.duplicate(true);altered[Batch.KEY].pieces["1"].top_grade_sha="0".repeat(64)
	if not ck(not food.distill.preview(altered,"starter","1").ok,"wrong terminal provenance rejected before feeding"):end_();return
	food.distill_serve.pressed.emit()
	if not ck(food.pending.get("pet_uid")==score.birth6.uid and food.pending.growth.earned==1200,"same pet, 18000 original energy / local15 = 1200"):end_();return
	food.confirm.pressed.emit();cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var pet=cold.profile.pets.starter
	if not ck(cold.ok and not cold.profile.inventory.has(Batch.ITEM) and not cold.profile.inventory.has(id) and pet[Feed.KEY].crystals==1 and pet.birth6.uid==score.birth6.uid and int(pet.level)*int(b.values.pet_level_xp)+int(pet.xp)==int(score.level)*int(b.values.pet_level_xp)+int(score.xp)+1200 and cold.profile.gold==8810 and Marker.inspect(cold.profile).pieces==old.pieces,"true persisted level gain / 10 writes, no change to other equipment"):end_();return
	end_()
func needle_position(data:PackedByteArray,needle:PackedByteArray)->int:
	var found=-1
	for i in range(data.size()-needle.size()+1):
		if data[i]==needle[0] and data.slice(i,i+needle.size())==needle:
			if found!=-1:return -1
			found=i
	return found
