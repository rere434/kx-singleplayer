extends SceneTree
const Socket=preload("res://game/socket_smith.gd")
const Repair=preload("res://game/durability_smith.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Forge=preload("res://game/equipment_forge.gd")
const RobeVendor=preload("res://game/robe_shop.gd")
const BootVendor=preload("res://game/armor_shop.gd")
const Sale=preload("res://game/ordinary_resale.gd")
var bad=[];var n=0
func ck(ok:bool,msg:String):
	n+=1
	if not ok:bad.append(msg);printerr("ARMOR_COMPLETE_FAIL ",msg)
func _initialize():call_deferred("run")
func put(path:String,bytes:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(bytes);f.close()
func tx(s,p,op:String,id:String,w:Callable,gem:String="",hole:int=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,w).ok
func model(b,p):
	var s=Sim.new().setup(b);s.start(p,431);return s
func run():
	var h=OS.get_environment("HOME");var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-armor-complete-guard-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://guard_fixture")
	for path in ["version.dat","ini/EquipmentName.ini","ini/sdb_tsv/ItemType.tsv","ini/shop.dat","ini/EquipImprove.dat","ini/EquipConvert.ini"]:
		var target=src.path_join(path);DirAccess.make_dir_recursive_absolute(target.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(path),target)==OK,"isolated fixture file "+path)
	var s=Socket.new();var wear=Repair.new();var f=Forge.new()
	if not s.setup(src) or not wear.setup(src) or not f.load_local(src).ok:printerr(s.facts.error,wear.facts.error,f.error);quit(3);return
	var facts=s.facts
	ck(facts.robe_items.size()==24 and facts.boots_items.size()==8 and facts.belt_items.size()==8 and wear.facts.robe_items.size()==24 and wear.facts.boots_items.size()==8 and f.robe_routes.size()==18 and f.routes.size()==23 and f.graded_routes.size()==44,"real all ordinary armor families with original 18 new clothing level edges")
	for id in facts.robe_items:
		ck(facts.row(id).armor_slot=="robe" and facts.row(id).gems.size()==9 and facts.compatible(id,"8001015") and not facts.compatible(id,"8001007") and not facts.compatible(id,"8001004") and wear.facts.row(id).max==State.wear_cap(facts.row(id)),"source robe slot, life/speed/mana only "+id)
	for id in facts.boots_items:
		ck(facts.row(id).armor_slot=="boots" and facts.row(id).gems.size()==6 and facts.compatible(id,"8001016") and facts.compatible(id,"8001019") and not facts.compatible(id,"8001013") and not facts.compatible(id,"8001007") and not facts.compatible(id,"8001004") and wear.facts.row(id).max==State.wear_cap(facts.row(id)),"original shoe restriction "+id)
	ck(not facts.has("201000") and not wear.facts.has("201000") and f.target("201000")=="","cash/event cloak isn't ordinary robe")
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.armor.load_local(src)
	var cr=Role.new();cr.load_local(external);var grow=Growth.new().setup(b)
	var p=cr.candidate(grow,1,0,"验甲","adventure").profile
	var w=func(_p):return {"ok":true}
	var fail=func(_p):return {"ok":false}
	p.level=60;p.gold=20000;p.inventory={"131000":2,"132000":1,"181000":2,"180000":1,"160000":1}
	var own="131000";var other="132000";var shoe="181000";var belt="160000";var target="131010";var boot_target="181010"
	ck(b.armor.change(p,own,false,w).ok and b.armor.change(p,shoe,false,w).ok and b.armor.change(p,belt,false,w).ok,"three real independent armor slots worn")
	ck(tx(s,p,"buy_drill","",w) and s.preview(p,"open",own).ok and not s.preview(p,"open",other).ok and not f.preview(p,other).ok,"wrong school cannot use drill or forge even valid held raw row")
	var stale=s.quote(p,"open",own);var old=p.duplicate(true)
	ck(stale.ok and not s.commit(p,stale.token,fail).ok and p==old,"failed save leaves drill, profile and unopened piece")
	ck(tx(s,p,"open",own,w) and tx(s,p,"buy_gem","",w,"8001013") and tx(s,p,"inlay",own,w,"8001013"),"one earned/fixture purchased original life stone for own robe")
	ck(tx(s,p,"buy_drill","",w) and tx(s,p,"open",shoe,w) and tx(s,p,"buy_gem","",w,"8001016") and not s.preview(p,"inlay",shoe,"8001013").ok and tx(s,p,"inlay",shoe,w,"8001016"),"shoe opens normally but never life")
	ck(tx(s,p,"buy_drill","",w) and tx(s,p,"open",belt,w) and tx(s,p,"buy_gem","",w,"8001014") and tx(s,p,"inlay",belt,w,"8001014"),"existing belt still works simultaneously")
	var before=model(b,p);var plain=p.duplicate(true)
	for id in [own,shoe,belt]:plain[State.KEY].pieces[id].socket.gem=""
	var ref_=model(b,plain)
	ck(before.units.hero1.max_hp==ref_.units.hero1.max_hp+1300 and before.units.hero1.spd==ref_.units.hero1.spd+50 and before.units.hero2.max_hp==ref_.units.hero2.max_hp,"actual native life 500+800 on independent robe plus belt, boot spd50, only wearer")
	var receipt={"result":"win","battle_id":"armor-fixture","units":[{"id":"hero1","side":"ally","source_appearance":Role.get_role(p).avatar,"name":Role.get_role(p).name}]}
	var yuan_receipt=receipt.duplicate(true);yuan_receipt.yuanying={"active":"yuan"};old=p.duplicate(true)
	ck(Repair.settled(p,b,yuan_receipt)=="" and p==old,"no owner wear when Yuan in hero seat")
	ck(Repair.settled(p,b,receipt).contains("耐久") and State.wear_lost(p,own)==10 and State.wear_lost(p,shoe)==10 and State.wear_lost(p,belt)==10,"owner ordinary win wears three independent pieces once")
	var robe_uid=State.record(p,own).uid;var shoe_uid=State.record(p,shoe).uid;var belt_uid=State.record(p,belt).uid
	var q=f.quote(p,own);old=p.duplicate(true)
	ck(q.ok and not f.commit(p,q.token,fail).ok and p==old,"failed robe upgrade does not move any UID")
	q=f.quote(p,own)
	ck(q.ok and f.commit(p,q.token,w).ok and State.record(p,target).uid==robe_uid and State.record(p,own).is_empty() and p.inventory[own]==1 and b.armor.worn(p,"robe")==target,"correct same school garment upgrade with original second ID; plain twin unaffected")
	q=f.quote(p,shoe);ck(q.ok and f.commit(p,q.token,w).ok and State.record(p,boot_target).uid==shoe_uid and p.inventory[shoe]==1 and State.record(p,belt).uid==belt_uid,"shoe and belt separate markers remain")
	var alien=p.duplicate(true);alien[State.KEY].pieces[other]={"uid":int(alien[State.KEY].next),"rank":0,"points":0,"wear":10};alien[State.KEY].next+=1
	ck(not wear.preview(alien,"normal",other).ok and not s.preview(alien,"open",other).ok,"wrong-school forged marked piece cannot use service")
	var rv=RobeVendor.new();var av=BootVendor.new();var rs=Sale.new();var bs=Sale.new()
	ck(rv.load_local(src).ok and av.load_local(src).ok and rs.setup(src,rv).ok and bs.setup(src,av).ok,"true vendor resale with original sources")
	ck(rs.forge_floor(target)==31+f.fee(own) and rs.unit_price(target)<rs.forge_floor(target),"robe resale anti-arbitrage uses cheaper verified upgrade path")
	ck(not rs.preview(p,target,1).ok and not bs.preview(p,boot_target,1).ok,"socketed worn robe and boot protected")
	ck(b.armor.change(p,own,false,w).ok and b.armor.change(p,shoe,false,w).ok and Repair.settled(p,b,receipt).contains("耐久") and State.pure_wear(p,own) and State.pure_wear(p,shoe),"actually worn old plain copies receive own durability mark, no socket")
	ck(b.armor.change(p,own,true,w).ok and b.armor.change(p,shoe,true,w).ok,"ordinary pure marked copies unwear")
	var sale=rs.quote(p,own,1);var fine=State.record(p,target).duplicate(true)
	ck(sale.ok and sale.total<sale.unit and rs.commit(p,sale.token,w).ok and not p.inventory.has(own) and State.record(p,target)==fine,"pure wear robe sold discounted; keeps socketed upgraded one")
	sale=bs.quote(p,shoe,1);fine=State.record(p,boot_target).duplicate(true)
	ck(sale.ok and sale.total<sale.unit and bs.commit(p,sale.token,w).ok and not p.inventory.has(shoe) and State.record(p,boot_target)==fine,"ordinary worn shoes discounted; marked upgrade survives")
	var file=src.path_join("ini/shop.dat");var data=FileAccess.get_file_as_bytes(file);var changed=data.duplicate();changed.append_array("\n[Shop2]\n".to_utf8_buffer());put(file,changed)
	ck(not facts.item_current(target,true) and not wear.facts.item_current(target,true) and s.setup(src) and s.facts.robe_items.is_empty() and s.facts.boots_items.size()==8 and s.facts.belt_items.size()==8,"corrupt clothing merchant fails closed while other genuine armor families reopen")
	put(file,data);ck(s.setup(src) and s.facts.robe_items.size()==24,"restored alternate source")
	print("ARMOR_COMPLETE_GUARD ",JSON.stringify({"checks":n,"errors":bad,"clothes":24,"shoes":8,"new_edges":18}));quit(0 if bad.is_empty() else 1)
