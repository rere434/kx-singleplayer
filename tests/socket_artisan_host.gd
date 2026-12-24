extends "res://tests/native_workshop_host.gd"
func mark_and_visit(id:String,cell:Vector2i)->bool:
	w.open_poi_view();var view=w._poi_dialog;var end=Time.get_ticks_msec()+20000
	while not view._loaded and Time.get_ticks_msec()<end:await process_frame
	if not view._loaded:return false
	for i in range(1,view._domain.item_count):
		if view._domain.get_item_metadata(i)!="1000":continue
		view._domain.select(i);view._domain.item_selected.emit(i)
		for j in view._detail.size():
			var r=view._detail[j]
			if r.kind!="原NPC图标" or str(r.get("npc_id",""))!=id or r.cell!=[cell.x,cell.y]:continue
			view._list.select(j);view._list.item_selected.emit(j)
			if not view.mark_selection() or w.state().poi_npc_id!=id or not w.move_to_cell(cell):return false
			for t in 180:w._process(.1)
			return w.request_source_quest() and h.blocked() and h.current.id==id
	return false
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1]
	var real=Facts.new();real.load_facts(orig)
	for v in [["1668","灵宝仙",[217,287],[220,287],"nimbus_smith"],["1688","齐大师",[215,288],[216,291],"weapon_holes"]]:
		var a=real.records.get(v[0],{})
		if not ck(a.get("nickname")==v[1] and a.get("cell")==v[2] and a.get("approach")==v[3] and a.get("kind")==v[4] and not a.has("shop") and real.current(true,v[4]),"native source joins, navigation ≠ occupied tile "+v[0]+": "+str(real.issues.get(v[0],""))):done();return
	var seed=Disk.read_json(args[2]);var copy=Disk.write_first_slot(SLOT,seed.value);revision=copy.sha256;p=Disk.unpack_slot(seed.value).profile
	if not ck(copy.ok and p.wins==35 and p.gold==9026 and p.inventory.get("110010")==35 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base) and b.load_sockets(base),"original role/catalog, 35 earned wins; no test credits"):done();return
	var before_pairs=p.local_paired_jewelry_v1.duplicate(true);var before_weapon=State.record(p,"431121").duplicate(true)
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth"),"authored fixture terrain only; not a fully walkable original city claim"):done();return
	w.add_child(h);h.setup(w,p,base,write,b);w.source_quest_requested.connect(func(d,i,c):visit_notes.append([d,i,c]))
	var prov=Q.new();prov.setup(b.quality_source,b.socket_source)
	for i in 2:
		var buy=prov.quote(p,"buy")
		if not ck(buy.ok and prov.commit(p,buy.token,write).ok,"separate normal procurement of one 54-silver white stone"):done();return
		var mend=prov.quote(p,"mend","110010")
		if not ck(mend.ok and prov.commit(p,mend.token,write).ok,"real bag item and stone→original good-quality gear"):done();return
	if not ck(writes==4 and p.gold==8918 and p.inventory.get("110011")==2 and p.inventory.get("110010")==33,"earned, exact two pieces / 108 silver / correct original material"):done();return
	if not ck(here("1668",Vector2i(5,2)) and h.shop.text=="装备灵气融合","separate NPC #1668 recognised by source, not art"):done();return
	h.chat.pressed.emit()
	if not ck(visit_notes==[["1000","1668",Vector2i(5,2)]] and writes==4 and h.offer(),"quest dialogue and service are independent / no visit fee"):done();return
	h.shop.pressed.emit();var n=h.page
	if not ck(is_instance_valid(n) and n.onsite and n.name=="EquipmentNimbus" and n.system.source.current(true) and n.art.diagnostics.get("Amalgamation_NimbusFuseBG",{}).get("loaded",false),"real local nimbus art, deep source at original NPC"):done();return
	var pos=n.ids.find("110011");if not ck(pos>=0,"two true copies eligible"):done();return
	n.main_pick.item_selected.emit(pos);n.donor_pick.item_selected.emit(pos);n.fuse.pressed.emit()
	if not ck(n.confirm.visible and n.system.pending.q.before==0 and n.system.pending.q.after==1 and writes==4,"preview consumes one spare good piece, gains one nimbus, not 6000/fake hole"):done();return
	n.reject.pressed.emit();if not ck(n.token==0 and p.inventory.get("110011")==2,"cancel retains both"):done();return
	n.fuse.pressed.emit();rejected=true;n.confirm.pressed.emit();rejected=false
	if not ck(writes==4 and p.inventory.get("110011")==2,"simulated failed save keeps both, no fake UID"):done();return
	n.fuse.pressed.emit();var old_write=n.persist_profile;n.confirm.pressed.emit()
	var piece=State.record(p,"110011");var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(writes==5 and cold.ok and cold.profile.gold==8918 and cold.profile.inventory.get("110011")==1 and int(piece.get("nimbus",{}).get("points",-1))==1 and not piece.has("socket") and cold.profile.local_paired_jewelry_v1==before_pairs and State.record(cold.profile,"431121")==before_weapon,"cold native transaction: one extra gear consumed, UID "+str(piece.get("uid",0))+" +1 nimbus, no socket or collateral mutation"):done();return
	n.back_requested.emit()
	if not ck(not old_write.call(p).ok and await mark_and_visit("1688",Vector2i(7,4)) and h.chat.disabled and h.shop.text=="主手武器开洞","visit expired; distinct counterpart identified at #1688"):done();return
	h.shop.pressed.emit();var g=h.page
	if not ck(is_instance_valid(g) and g.name=="WeaponPunch" and g.hand=="431121" and g.art.tex("bg",1)!=null and g.art.tex("choice")!=null and g.options.keys()==["open_weapon","open_weapon2"],"native extant dialog/background and only two actual main-hand choices"):done();return
	var fs=g.system.facts
	if not ck(fs.material_current(State.BLOOD,true) and fs.materials[State.BLOOD].name=="血脂石" and g.options.open_weapon.text.contains("3颗") and g.options.open_weapon2.text.contains("10颗") and g.options.open_weapon.disabled and g.options.open_weapon2.disabled,"original 8003010; 3/10, neither spirit nor nonweapon drill nor free refill"):done();return
	for bad in ["buy_blood3","open_blood3","inlay","open","equipment_exchange","offhand"]:g.ask(bad)
	if not ck(g.token==0 and writes==5 and State.record(p,"431121")==before_weapon,"no vendor/exchange/gem/offhand mutation through the focused desk"):done();return
	var target=base.path_join("ini/MapDestination.ini");var orig_bytes=FileAccess.get_file_as_bytes(target);var file=FileAccess.open(target,FileAccess.WRITE);file.store_buffer("[broken]".to_ascii_buffer());file.close()
	if not ck(not h._still(h.serial,true) and not g.persist_profile.call(p).ok and writes==5,"source navigation table changed in TEMP only, cannot commit at station"):done();return
	var damaged=Facts.new();damaged.load_facts(base)
	if not ck(not damaged.records.has("1668") and not damaged.records.has("1688") and damaged.records.has("1") and damaged.current(true,"grocery"),"navigation corruption only closes the two affected services, not ordinary merchants"):done();return
	file=FileAccess.open(target,FileAccess.WRITE);file.store_buffer(orig_bytes);file.close();h.close()
	print("NATIVE_ARTISAN_RECEIPT ",JSON.stringify({"gold":cold.profile.gold,"writes":writes,"uid":piece.uid,"nimbus":piece.nimbus.points,"main_hand":"431121","weapon_unchanged":true,"no_city_art_claim":true}));done()
