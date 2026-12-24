extends SceneTree
const Socket=preload("res://game/socket_smith.gd")
const Repair=preload("res://game/durability_smith.gd")
const State=preload("res://game/addition_state.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Forge=preload("res://game/equipment_forge.gd")
const Vendor=preload("res://game/armor_shop.gd")
const Resale=preload("res://game/ordinary_resale.gd")
var errors=[];var n=0
func ck(v:bool,msg:String):
	n+=1
	if not v:errors.append(msg);printerr("BELT_FAIL ",msg)
func _initialize():call_deferred("run")
func transact(s,p,op:String,id:String,writer:Callable,gem:String="",hole:=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,writer).ok
func repair(s,p,op:String,id:String,writer:Callable)->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,writer).ok
func model(b,p):
	var sim=Sim.new().setup(b);sim.start(p,91);return sim
func put(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-belt-gems-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://belt_fixture")
	for parts in [["version.dat"],["ini","StrRes.ini"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","EquipConvert.ini"],["ini","EquipImprove.dat"],["ini","shop.dat"]]:
		var rel="/".join(parts);var dest=src.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"temporary copy "+rel)
	var s=Socket.new();var repairer=Repair.new()
	if not s.setup(src) or not repairer.setup(src):printerr(s.facts.error," ",repairer.facts.error);quit(3);return
	ck(s.facts.items.size()==85 and s.facts.belt_items.size()==8 and repairer.facts.belt_items.size()==8 and s.facts.materials.size()==20,"85 accessories + exactly eight distinct original belt rows; 18 real usable stones")
	if not errors.is_empty():print("BELT_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(1);return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.armor.load_local(src)
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(b);var p=role.candidate(g,1,0,"验带").profile
	var base="160000";var next="160010";var agility="161000";var shoe="181000";var charm="110010";var mirror="121000"
	p.level=60;p.gold=10000;p.inventory={base:2,agility:1,shoe:1,charm:1,mirror:1};p.armor_worn_v1={"belt":base,"boots":shoe};p.equipped=charm
	var writer=func(_p):return {"ok":true}
	var baseline=model(b,p)
	var facts=s.facts
	ck(facts.row(base).gems.size()==15 and facts.row(agility).gems.size()==15 and facts.has(shoe) and not facts.compatible(shoe,"8001013") and not facts.compatible(charm,"8001013") and not facts.compatible(mirror,"8001013") and not facts.compatible(base,"8001007"),"only verified belt original slots support life, no copied reduction, no boots or accessory life")
	for id in ["8001013","8001014","8001015"]:
		var spec=facts.gem_catalog[id];var fx=State.gem_effects({"socket":{"gem":id}},{"socket_gems":facts.row(base).gems})
		ck(fx.life==spec.value and spec.source_numeric,"native belt HP"+str(spec.value))
	ck(transact(s,p,"buy_drill2","",writer) and not s.quote(p,"open2",base).ok,"actual second tool cannot skip first")
	ck(transact(s,p,"buy_drill","",writer) and s.preview(p,"open",shoe).ok and transact(s,p,"open",base,writer),"original nonweapon tools accept true shoes and belt; do not consume shoe materials here")
	ck(transact(s,p,"buy_gem","",writer,"8001013") and not s.quote(p,"inlay",charm,"8001013").ok and transact(s,p,"inlay",base,writer,"8001013"),"real held life +500 belongs to belt")
	var uid=State.record(p,base).uid;var with_hp=model(b,p)
	ck(with_hp.units.hero1.max_hp==baseline.units.hero1.max_hp+500 and with_hp.units.hero1.def==baseline.units.hero1.def and with_hp.units.hero2.max_hp==baseline.units.hero2.max_hp,"exact life on real main belt only, original defense unchanged")
	ck(transact(s,p,"open2",base,writer) and transact(s,p,"buy_gem","",writer,"8001020") and transact(s,p,"inlay",base,writer,"8001020",2),"real independent middle mana second hole")
	var both=model(b,p)
	ck(both.units.hero1.max_hp==baseline.units.hero1.max_hp+500 and both.units.hero1.max_mp==baseline.units.hero1.max_mp+400 and State.record(p,base).socket.gem2=="8001020" and p.inventory[base]==2,"same physical belt, two independent effects")
	ck(transact(s,p,"buy_gem","",writer,"8001014") and transact(s,p,"replace",base,writer,"8001014",1),"actual replace life middle tier")
	ck(transact(s,p,"buy_gem","",writer,"8001015") and transact(s,p,"replace",base,writer,"8001015",1) and State.record(p,base).socket.gem2=="8001020" and model(b,p).units.hero1.max_hp==baseline.units.hero1.max_hp+1000,"true high life replacement, other hole remains")
	ck(not p.inventory.has("8001013") and not p.inventory.has("8001014") and not p.inventory.has("8001015"),"old replaced gems destroyed without refund")
	p[State.KEY].pieces[base].wear=20
	var alt=b.armor.change(p,agility,false,writer)
	ck(alt.ok and model(b,p).units.hero1.max_hp==baseline.units.hero1.max_hp and model(b,p).units.hero1.max_mp==baseline.units.hero1.max_mp and State.record(p,base).uid==uid,"ordinary different belt gets no life/mana, marked original retained")
	ck(b.armor.change(p,base,false,writer).ok and model(b,p).units.hero1.max_hp==baseline.units.hero1.max_hp+1000,"rewearing actual marked belt restores all stats")
	var forge=Forge.new();ck(forge.load_local(src).ok and forge.target(base)==next,"real white belt level route from original convert/store")
	var q=forge.quote(p,base);var before=p.duplicate(true)
	ck(q.ok and not forge.commit(p,q.token,func(_p):return {"ok":false}).ok and p==before,"failed forge write preserves both stones and wear")
	q=forge.quote(p,base)
	ck(q.ok and forge.commit(p,q.token,writer).ok and State.record(p,next).uid==uid and State.record(p,next).socket.gem=="8001015" and State.record(p,next).socket.gem2=="8001020" and State.wear_lost(p,next)==20 and p.inventory[base]==1 and b.armor.worn(p,"belt")==next,"real level change same UID, both gems and wear, ordinary twin unaffected")
	p[State.KEY].pieces[next].wear=500
	var broken=model(b,p);var naked=p.duplicate(true);naked.armor_worn_v1.erase("belt");var reference=model(b,naked)
	ck(broken.units.hero1.max_hp==reference.units.hero1.max_hp and broken.units.hero1.max_mp==reference.units.hero1.max_mp and broken.units.hero1.def==reference.units.hero1.def and not s.quote(p,"replace",next,"8001015",1).ok and not forge.quote(p,next).ok,"broken belt disables original defense + both socket effects, blocks replacement/forge")
	ck(b.armor.change(p,next,true,writer).ok and not b.armor.change(p,next,false,writer).ok,"broken belt can be removed, not re-worn")
	ck(repair(repairer,p,"buy","",writer) and repair(repairer,p,"special",next,writer) and b.armor.change(p,next,false,writer).ok and State.record(p,next).socket.gem=="8001015" and State.wear_lost(p,next)==0,"true special repairs same belt, re-equip allowed")
	var actual=model(b,p);ck(actual.units.hero1.max_hp==reference.units.hero1.max_hp+1000 and actual.units.hero1.max_mp==reference.units.hero1.max_mp+400 and actual.units.hero1.def>reference.units.hero1.def,"special repair restores all original and distinct gem attributes")
	# A different, genuinely worn but unenhanced belt may be sold without destroying the twin.
	p.inventory[agility]=2
	ck(b.armor.change(p,agility,false,writer).ok,"ordinary agility belt actually worn")
	var rr=Role.get_role(p);var receipt={"result":"win","battle_id":"belt-pure","units":[{"id":"hero1","side":"ally","source_appearance":rr.avatar,"name":rr.name}]}
	ck(Repair.settled(p,b,receipt).contains("耐久") and State.pure_wear(p,agility) and p.inventory[agility]==2,"pure physical belt marker created, twin ordinary")
	ck(b.armor.change(p,agility,true,writer).ok,"unequip pure worn belt before resale")
	var vendor=Vendor.new();var resale=Resale.new();ck(vendor.load_local(src).ok and resale.setup(src,vendor),"actual original armor merchant and its resale source")
	var offer=resale.quote(p,agility,1);var cash=int(p.gold)
	ck(offer.ok and offer.wear_mark.uid==State.record(p,agility).uid and offer.total<offer.unit and resale.commit(p,offer.token,writer).ok and p.inventory[agility]==1 and State.record(p,agility).is_empty() and int(p.gold)==cash+offer.total and State.record(p,next).uid==uid,"ordinary belt resale consumes only the selected worn UID, retains ordinary twin and unrelated upgraded belt")
	var shopfile=src.path_join("ini/shop.dat");var raw=FileAccess.get_file_as_bytes(shopfile);var changed=raw.duplicate();changed.append_array("\n[Shop4]\n".to_utf8_buffer());put(shopfile,changed)
	ck(not facts.item_current(next,true) and not facts.piece_ok(next,State.record(p,next)) and not repairer.facts.item_current(next,true),"stale belt-specific merchant evidence rejects actual state")
	ck(s.setup(src) and s.facts.belt_items.is_empty() and s.facts.items.size()==85 and s.facts.materials.size()==20 and s.facts.robe_items.size()==24,"missing Shop4 disables both shoes and belts, preserves 85 accessories and robe life gems")
	put(shopfile,raw);ck(s.setup(src) and s.facts.belt_items.size()==8,"restored original independently")
	print("BELT_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"restored_life_delta":1000,"restored_mana_delta":400,"source_belts":8}));quit(0 if errors.is_empty() else 1)
