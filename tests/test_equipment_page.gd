extends SceneTree
## No real save is opened. The only disk I/O test uses a uniquely named temporary file.
const UI=preload("res://app/equipment_page.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Battle=preload("res://game/battle_sim.gd")
const Disk=preload("res://app/persistence.gd")
var checks:=0
var failures:Array=[]
var dirty:=0
var backs:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures.append(label);printerr("EQUIP_FAIL ",label)
func _initialize():call_deferred("run")
func run():
	var src:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var book=Book.new();book.setup();var growth=Growth.new().setup(book)
	var p:Dictionary=growth.new_profile()
	var u=UI.new();root.add_child(u);u.training_preview=true;u.profile_changed.connect(func():dirty+=1);u.back_requested.connect(func():backs+=1)
	u.setup(p,growth,src);await process_frame
	ck(dirty==0 and u.selected=="" and u.cells.size()==40 and u.cells.all(func(b):return b.disabled),"fresh empty inventory, no phantom rewards, 40 visible places")
	ck(u.wear.disabled and u.clear_wear.disabled and u.detail.text.contains("战斗"),"use on empty blocked")
	ck(u.bag_view.get_node_or_null("Cell00")==null and u.equip_view.get_node("CharmSlot")==u.worn,"distinct native panels")
	var reward=growth.claim_reward(p,{"result":"win","battle_id":"gear-test"})
	ck(reward.ok and p.inventory=={"110010":1},"real victory loot creates exactly the first charm")
	u.refresh();u.cells[0].pressed.emit()
	ck(u.selected=="110010" and u.detail.text.contains("水纹佩符") and u.quantities[0].text=="1","icon identifies real owned row")
	if not src.is_empty():
		ck(u.equip_native and u.backgrounds.equip.get_size()==Vector2(399,499),"read native equipment backing with transparent padding cropped")
		ck(u.bag_native and u.backgrounds.bag.get_size()==Vector2(344,312),"load matching native 8×5 ordinary bag")
		ck(u.model_evidence.native and u.model_evidence.id=="player_0001" and u.model_evidence.parts.size()==4,"real female paperdoll has original body, hair, head, weapon")
		ck(u._frame0(u.item_index,"Item110010","data/itemminicon/")=="data/itemminicon/111090.dds" and u._frame0(u.item_index,"Item111010","data/itemminicon/")=="data/itemminicon/111130.dds" and u.cells[0].icon!=null,"real icon via ItemMinIcon, not a guessed sprite")
		ck(u._frame0("[X]\nFrame0=../../somewhere.dds","X","data/itemminicon/")=="","path escape refused")
	else:
		ck(not u.equip_native and not u.bag_native and not u.avatar.visible and u.model_hint.visible,"resource-free mode is explicitly schematic")
	p.level=12;u.refresh();u.apply_wear()
	ck(u.wear.disabled and p.equipped=="" and dirty==0,"underlevel refuses without write")
	var sim=Battle.new().setup(book);sim.start(p,1);var base=sim.units.hero1.duplicate()
	p.level=13;u.refresh();u.wear.pressed.emit()
	ck(p.equipped=="110010" and dirty==1 and p.inventory["110010"]==1 and u.flags[0].text=="佩" and u.wear.disabled,"first real wear preserves ownership and assigns slot")
	sim.start(p,1);var water=sim.units.hero1.duplicate()
	ck(water.max_mp==base.max_mp+8+roundi(base.max_mp*.04) and water.max_hp==base.max_hp and int(u.stat_values[1].text)==water.max_mp,"real battle MP changed and the UI matches")
	u.apply_wear();ck(dirty==1,"same wear is idempotent")
	p.inventory["111010"]=2;u.refresh();u.cells[1].pressed.emit();u.wear.pressed.emit();sim.start(p,1)
	ck(p.equipped=="111010" and dirty==2 and p.inventory["110010"]==1 and p.inventory["111010"]==2,"replace fire/water on the one existing slot; quantities unaltered")
	ck(sim.units.hero1.max_mp==base.max_mp and sim.units.hero1.max_hp==base.max_hp+28+roundi(base.max_hp*.04) and int(u.stat_values[0].text)==sim.units.hero1.max_hp,"no stacking after swap; true fire HP")
	u.names_switch.pressed.emit()
	ck(u.control_info.text.contains("第二主角") and int(u.stat_values[0].text)==sim.units.hero2.max_hp,"second actor preview reports non-equipped stats")
	if not src.is_empty():
		ck(u.model_evidence.native and u.model_evidence.id=="player_0003" and u.model_evidence.parts.size()==4 and u.cells[1].icon!=null and u.cells[1].icon!=u.cells[0].icon,"distinct native male model and two true different charm icons")
	var tmp:=OS.get_temp_dir().path_join("kx-equip-test-%s-%s.json"%[str(OS.get_process_id()),str(Time.get_ticks_usec())])
	var world={"cell":[20,20],"leader":1}
	ck(Disk.write_json(tmp,Disk.pack_slot(p,world,"test")).ok,"write isolated temp slot for persistence check")
	var restored=Disk.unpack_slot(Disk.read_json(tmp).value)
	ck(restored.profile.equipped=="111010" and restored.world.leader==1 and restored.profile.inventory["111010"]==2,"reload JSON preserves exact gear count, wearer and world leader")
	DirAccess.remove_absolute(tmp)
	u.clear_wear.pressed.emit();ck(p.equipped=="111010" and dirty==2 and u.clear_wear.disabled,"viewing second actor cannot unload first actor equipment")
	u.names_switch.pressed.emit();u.clear_wear.pressed.emit();sim.start(p,1)
	ck(p.equipped=="" and dirty==3 and sim.units.hero1.max_hp==base.max_hp and sim.units.hero1.max_mp==base.max_mp,"unequip restores baseline and consumes nothing")
	var n:=dirty;p.inventory["999990"]=2;u.refresh();u.cells[2].pressed.emit();u.apply_wear()
	ck(u.selected=="999990" and u.detail.text.contains("未接入") and u.wear.disabled and dirty==n,"unknown loot visible counted and inert")
	for i in 45:p.inventory["999"+str(i).pad_zeros(5)]=1
	u.refresh();u.next.pressed.emit()
	ck(u.page==1 and not u.cells[0].disabled and u.owned.size()==48 and u.cells[7].disabled==false and u.cells[8].disabled and u.next.disabled,"no 40-item hard cap; pages are real")
	u.prev.pressed.emit();ck(u.page==0 and u.prev.disabled,"returns to first page")
	u.back.pressed.emit();ck(backs==1,"back signal to host training or field")
	print("EQUIPMENT_UI ",checks-failures.size(),"/",checks," ; authentic=",not src.is_empty(),"; hp/mp baseline=",base.max_hp,"/",base.max_mp," water=",water.max_mp)
	u.free();await process_frame;quit(0 if failures.is_empty() else 1)
