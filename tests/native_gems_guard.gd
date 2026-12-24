extends SceneTree
const Smith=preload("res://game/socket_smith.gd")
const Src=preload("res://game/socket_source.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Quality=preload("res://game/quality_smith.gd")
const Add=preload("res://game/addition_smith.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var errors=[];var n=0
func ck(v:bool,msg:String):
	n+=1
	if not v:errors.append(msg);printerr("GEMS_FAIL ",msg)
func _initialize():call_deferred("run")
func transaction(s,p,op:String,id:String,writer:Callable,gem:String="",hole:=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,writer).ok
func put(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func model(b,p):
	var sim=Sim.new().setup(b);sim.start(p,91);return sim
func direct(sim,total:int)->int:
	var e=[];var v=sim.units.hero1;var hp=int(v.hp)
	sim._apply(e,sim.units.enemy1,v,"attack",total)
	return hp-int(v.hp)
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-native-gems-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://native_gems_fixture")
	for parts in Src.FILES+[["ini","EquipConvert.ini"],["ini","EquipImprove.dat"],["ini","ItemAdd.ini"],["ini","ItemAdditionExp.ini"],["ini","ItemAdditionLimit.ini"]]:
		var rel="/".join(parts);var dest=src.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"temporary copy "+rel)
	var s=Smith.new();if not s.setup(src):printerr(s.facts.error);quit(3);return
	var catalog=s.facts.gem_catalog
	ck(catalog.size()==21 and s.facts.items.size()==85 and s.facts.materials.size()==17,"all original 21, 15 live plus true tools, 85 forms")
	for i in range(8001001,8001022):ck(catalog.has(str(i)),"actual native gem "+str(i))
	if not errors.is_empty():print("NATIVE_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"catalog":catalog.keys()}));quit(1);return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_additions(src);b.load_sockets(src)
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(b);var p=role.candidate(g,1,0,"验石").profile
	var wrist="121000";var charm="110010";var ear=""
	for id in Gear.IDS:
		if Gear.slot_for(id)=="ear":ear=id;break
	p.level=50;p.gold=10000;p.inventory={wrist:2,charm:1,ear:1};p.equipment_slots={"wrist":wrist,"ear":ear};p.equipped=charm
	var writer=func(_p):return {"ok":true}
	var initial=model(b,p)
	for id in catalog:
		var spec=catalog[id]
		if not spec.live:continue
		var slot_id=charm if spec.kind=="reduction" else wrist
		var effects=State.gem_effects({"socket":{"gem":id}},b.catalog.items[slot_id])
		ck(effects[spec.kind]==int(spec.value)+(1 if spec.kind=="power" and int(spec.rank)==3 else 0),"actual native amount including separate universal high-rank point "+spec.name)
	ck(not s.quote(p,"buy_gem",wrist,"8001004").ok and not s.quote(p,"buy_gem",wrist,"8001013").ok and s.quote(p,"buy_gem",wrist,"8001010").ok and s.quote(p,"buy_gem",wrist,"8001001").ok,"damage/life unsupported in fixture, power and XP is live by actual source")
	ck(transaction(s,p,"buy_drill2","",writer) and not s.quote(p,"open2",wrist).ok,"real second tool held but cannot skip first")
	ck(transaction(s,p,"buy_drill","",writer) and transaction(s,p,"open",wrist,writer),"native first hole")
	var uid=State.record(p,wrist).uid
	ck(State.record(p,wrist).socket=={"holes":1,"spirit":6000,"gem":""},"legacy first-hole structure unchanged")
	ck(transaction(s,p,"open2",wrist,writer) and State.record(p,wrist).socket.holes==2 and State.record(p,wrist).socket.spirit==24000 and not s.quote(p,"open2",wrist).ok,"true second native tool adds 18000; cannot reopen")
	ck(transaction(s,p,"buy_gem","",writer,"8001020") and transaction(s,p,"inlay",wrist,writer,"8001020",1),"actual middle mana +400")
	ck(transaction(s,p,"buy_gem","",writer,"8001018") and transaction(s,p,"inlay",wrist,writer,"8001018",2),"actual high speed +100 on other hole")
	var equipped=model(b,p)
	ck(equipped.units.hero1.max_mp==initial.units.hero1.max_mp+400 and equipped.units.hero1.spd==initial.units.hero1.spd+100 and equipped.order.find("hero1")<=initial.order.find("hero1") and equipped.units.hero2.spd==initial.units.hero2.spd and equipped.units.hero2.max_mp==initial.units.hero2.max_mp,"two independent effects, earlier/unchanged best action order, other participant unaffected")
	ck(int(equipped.units.hero1.socket_recorded_power)==1 and not equipped.units.hero1.local_battle_power.socket_components.help34,"partial source: known high gem retained, unproved nonweapon hole points excluded")
	var original_help=external.path_join("ini/Helptxt.ini");var local_help=src.path_join("ini/Helptxt.ini")
	ck(DirAccess.copy_absolute(original_help,local_help)==OK,"attach original 5670 Help34 to otherwise identical fixture")
	var verified=model(b,p).units.hero1
	ck(int(verified.socket_recorded_power)==3 and verified.local_battle_power.socket_components.all_holes==2 and verified.atk==equipped.units.hero1.atk,"with verified sources: two actual worn holes plus one original high-gem point; no attack change")
	ck(transaction(s,p,"buy_gem","",writer) and not s.quote(p,"replace",wrist,State.MANA_GEM,1).ok,"downgrade refused despite owned lower gem")
	ck(transaction(s,p,"buy_gem","",writer,"8001021"),"actual high mana stone acquired")
	var q=s.quote(p,"replace",wrist,"8001021",1);var before=p.duplicate(true)
	ck(q.ok and q.message.contains("销毁原中级法力宝石") and not s.commit(p,q.token,func(_p):return {"ok":false}).ok and p==before,"replacement confirmation explicit old destruction, failed write no loss")
	ck(transaction(s,p,"replace",wrist,writer,"8001021",1) and not p.inventory.has("8001020") and not p.inventory.has("8001021") and State.record(p,wrist).socket.gem2=="8001018" and int(p.gold)==int(before.gold)-int(s.policy.replace_silver),"consume selected new high mana and discard old; other hole intact")
	ck(transaction(s,p,"buy_gem","",writer,"8001009") and not s.quote(p,"replace",wrist,"8001009",2).ok and p.inventory.get("8001009")==1,"wrist incompatible reduction even equal grade")
	# Original compatible charm/ear independent individually acquired materials.
	ck(transaction(s,p,"buy_drill","",writer) and transaction(s,p,"open",charm,writer) and transaction(s,p,"inlay",charm,writer,"8001009"),"high reduction fits actual charm")
	ck(transaction(s,p,"buy_drill","",writer) and transaction(s,p,"open",ear,writer) and transaction(s,p,"buy_gem","",writer,"8001008") and transaction(s,p,"inlay",ear,writer,"8001008"),"mid reduction fits actual ear")
	var both=model(b,p);var fx=Gear.socket_effects(p,b.catalog.items)
	ck(fx.mana==500 and fx.speed==100 and fx.reduction==9 and both.units.hero1.socket_reduce_pct==9 and both.units.hero2.get("socket_reduce_pct",0)==0,"independent two reduction equipment plus two different wrist stones")
	var bare=p.duplicate(true);bare[State.KEY].pieces[charm].socket.gem="";bare[State.KEY].pieces[ear].socket.gem=""
	var unarm=model(b,bare);var full=model(b,p)
	var dmg1=direct(unarm,1000);var dmg2=direct(full,1000)
	ck(dmg1==1000 and dmg2==910,"same seed actual incoming-hit pipeline 1000->910")
	# Controlled source-backed Lv70 candidate, original Yuan gate and the actual
	# two reductions applied above. Never alter a signed player slot.
	var with_yuan=p.duplicate(true);with_yuan.level=70
	var yq=Yuan.quote(with_yuan,external)
	ck(yq.ok and Yuan.commit(with_yuan,external,yq,writer).ok,"actual source and independent Yuan record")
	var yr=model(b,with_yuan)
	ck(yr.enable_yuanying(with_yuan,external) and yr.units.hero1.socket_reduce_pct==9 and not yr.yuan_reserve.has("socket_reduce_pct") and not yr.yuan_reserve.has("socket_recorded_power"),"equipment effects not copied into independently created reserve")
	if not yr.yuan_reserve.is_empty():
		ck(direct(yr,100)==91 and yr._swap_yuan() and direct(yr,100)==100 and yr._swap_yuan() and yr.units.hero1.socket_reduce_pct==9,"actual combat damage and both body swaps keep equipment-specific reduction")

	ck(Smith.reduction_pct([5,4],{"reduction_stack":"multiply_remaining","reduction_cap":30})>8.79 and Smith.reduction_pct([5,4],{"reduction_stack":"sum_percent","reduction_cap":7})==7.0,"configurable multiplying remainder and cap")
	var broken=p.duplicate(true);broken[State.KEY].pieces[wrist].wear=State.wear_cap(b.catalog.items[wrist]);broken[State.KEY].pieces[charm].wear=State.wear_cap(b.catalog.items[charm])
	var bare_broken=p.duplicate(true);Gear.change(bare_broken,"wrist","");Gear.change(bare_broken,"charm","")
	var bad=model(b,broken);var unequipped=model(b,bare_broken);ck(bad.units.hero1.max_mp==unequipped.units.hero1.max_mp and bad.units.hero1.atk==unequipped.units.hero1.atk and bad.units.hero1.spd==unequipped.units.hero1.spd and bad.units.hero1.socket_reduce_pct==4 and not s.quote(broken,"replace",wrist,"8001018",1).ok,"broken UID eliminates both stats and separate broken charm reduce; no repair via socket")
	p[State.KEY].pieces[wrist].wear=10
	var stone=Add.new();ck(stone.setup(src),"real additional original source ready")
	for op in ["buy","open","add"]:
		var step=stone.quote(p,op,wrist)
		ck(step.ok and stone.commit(p,step.token,writer).ok,"actual +1 material operation "+op)
	ck(State.record(p,wrist).rank==1 and State.record(p,wrist).socket.gem2=="8001018" and State.wear_lost(p,wrist)==10 and State.record(p,wrist).uid==uid,"actual +1 on two-hole marked item preserves both socket and durability")
	p.inventory["8003013"]=1
	var improve=Quality.new().setup(b.quality_source);var repair=preload("res://game/durability_smith.gd").new();var refused=improve.quote(p,"mend",wrist);var prepared=repair.setup(external);var rp=repair.quote(p,"normal",wrist);ck(refused.code=="wear" and prepared and rp.ok and repair.commit(p,rp.token,writer).ok,"pay for full repair on exact two-gem UID");var transfer=improve.quote(p,"mend",wrist)
	ck(transfer.ok and improve.commit(p,transfer.token,writer).ok and State.record(p,"121001").uid==uid and State.record(p,"121001").rank==1 and State.record(p,"121001").socket.gem=="8001021" and State.record(p,"121001").socket.gem2=="8001018" and State.wear_lost(p,"121001")==0 and p.inventory[wrist]==1,"actual two-gem wear marker survives grade without copying twin")
	var corrupt=p.duplicate(true);corrupt[State.KEY].pieces["121001"].socket.erase("gem2");ck(State.inspect(corrupt).is_empty(),"invalid 2nd-hole record refused")
	q=s.quote(p,"buy_gem","", "8001016");before=p.duplicate(true);var path=src.path_join("ini/sdb_tsv/ItemType.tsv");var raw=FileAccess.get_file_as_bytes(path);var changed=raw.duplicate();changed.append_array("\n8001016\tbad\n".to_utf8_buffer());put(path,changed)
	ck(q.ok and not s.commit(p,q.token,writer).ok and p==before,"stale source refuses same receipt");ck(not s.setup(src),"duplicate source invalid")
	put(path,raw);ck(s.setup(src),"source restored")
	var missing_text=raw.get_string_from_utf8().replace("高级法力宝石","未核宝石")
	put(path,missing_text.to_utf8_buffer())
	ck(s.setup(src) and not s.facts.gem_catalog.has("8001021") and not s.facts.piece_ok("121001",State.record(p,"121001")),"missing specific previously mounted gem refuses source-backed use")
	put(path,raw);ck(s.setup(src),"full source restored again")
	print("NATIVE_GEMS_GUARD ",JSON.stringify({"checks":n,"errors":errors,"catalog":catalog.size(),"mana_delta":400,"speed_delta":100,"direct_before":dmg1,"direct_after":dmg2}));quit(0 if errors.is_empty() else 1)
