extends "res://tests/high_armor_guard.gd"
const Gear=preload("res://game/accessory_catalog.gd")
const Src=preload("res://game/addition_source.gd")
const XP=preload("res://game/xp_gem_reward.gd")
func finish():
	print("ORDINARY_ADDITION_TWELVE_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func apply(s,p,op:String,id:String="",tier:int=1)->bool:
	var q=s.quote(p,op,id,tier);return q.ok and s.commit(p,q.token,saved).ok
func buy_open(s,p,tier:int)->bool:return apply(s,p,"buy","",tier) and apply(s,p,"open","",tier)
func run():
	var home=OS.get_environment("HOME");var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	if not ck(home.get_file().begins_with("kx-addition-twelve-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and not FileAccess.file_exists("user://high-armor-fixture.json") and src.is_absolute_path(),"fresh isolated settings and save"):finish();return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.load_additions(src);b.armor.load_local(src)
	var facts=b.addition_source;var add=Add.new()
	if not ck(add.setup(src,facts) and add.policy.max_rank==12 and facts.thresholds.size()==12 and facts.material_tiers.size()==11,"actual original ordinary rank12 and 11 separate pack grades"):finish();return
	print("ADDITION_TWELVE_COUNTS ",facts.rows.size(),"/",facts.advanced_rows.size(),"/",facts.armor_rows.size(),"/",facts.weapon_rows.size()," thresholds ", facts.thresholds, " contributions ",facts.contributions)
	var cumulative=0
	for rank in range(12):
		var step=State.THRESHOLDS[rank];cumulative+=step
		ck(facts.thresholds[str(rank)]==step and facts.contributions[str(rank+1)]==cumulative,"matching actual boundary and cumulative grade "+str(rank+1))
		if rank<11:ck(facts.material_tiers[str(rank+1)].pack==State.pack_id(rank+1) and int(facts.material_tiers[str(rank+1)].points)==cumulative,"actual grade pack source "+str(rank+1))
	ck(cumulative==144000 and not facts.material_tiers.has("12"),"ordinary to +12; no fabricated +12 stone")
	var catalog=facts.rows.duplicate();catalog.merge(facts.advanced_rows);catalog.merge(facts.armor_rows);catalog.merge(facts.weapon_rows) # 457 proved ordinary families only; converted branches have independent guards.
	if not ck(catalog.size()==2285 and facts.has("570070") and facts.row("570070").bonus.size()==12,"457 actual families x5 grade entries; dagger ordinary-only review"):finish();return
	var count=0;var families=0;var valid=true
	for id in catalog:
		var row=catalog[id];var prev=[]
		if id.ends_with("0"):families+=1
		for rank in range(1,13):
			var bonus=row.bonus.get(str(rank),[])
			if bonus.is_empty() or (not prev.is_empty() and (bonus.size()!=prev.size() or bonus==prev)):valid=false;break
			for i in prev.size():
				if bonus[i]<prev[i]:valid=false
			prev=bonus;count+=1
	ck(valid and count==27420 and families==457,"all real base rank vectors across five validated grade forms, monotone and distinct")
	var role=Role.new();role.load_local(src);var p=role.candidate(Growth.new().setup(b),1,0,"普通追加验证","adventure").profile
	p.level=130;p.gold=40000;p.inventory={"121061":2,State.STONE:1};p.equipment_slots={"wrist":"121061"}
	var id="121061";var level_dest="121071";var grade_dest="121072";var ledger=State.initial()
	ledger.next=2;ledger.stones=1;ledger.pieces[id]={"uid":1,"rank":1,"points":0,"wear":30,"socket":{"holes":2,"spirit":24000,"gem":"8001012","gem2":"8001021"}};p[State.KEY]=ledger
	ck(State.valid_material(p,State.inspect(p)) and not State.inspect(p).has(State.GRADE_SUPPLY),"legacy exact +1 ledger accepted unchanged")
	var before=Sim.new().setup(b);before.start(p,321);var base=before.units.hero1.duplicate(true);var old=p.duplicate(true)
	ck(not add.preview(p,"add",id,11).ok and p==old,"generic legacy +1 never treated as +11")
	var tamper=p.duplicate(true);tamper.inventory[State.STONE]=2
	ck(not add.preview(tamper,"buy","",11).ok and not add.preview(tamper,"add",id,1).ok,"unreceipted generic extra rejected, even buying or low use")
	var invalid=p.duplicate(true);invalid[State.KEY].pieces[id].rank=13
	ck(State.inspect(invalid).is_empty(),"unsupported +13 save marker never treated as ordinary")
	invalid=p.duplicate(true);invalid[State.KEY].pieces[id].rank=12;invalid[State.KEY].pieces[id].points=1
	ck(State.inspect(invalid).is_empty(),"invalid beyond terminal points refused")
	invalid=p.duplicate(true);invalid[State.KEY].pieces[id].rank=11;invalid[State.KEY].pieces[id].points=72000
	ck(State.inspect(invalid).is_empty(),"unresolved boundary points refused")
	if not ck(buy_open(add,p,2) and State.material_quantity(State.inspect(p),"stones",1)==1 and State.material_quantity(State.inspect(p),"stones",2)==1 and p.inventory[State.STONE]==2,"actual distinct +2 purchased/opened, aggregate generic stock matches old +1"):finish();return
	if not ck(apply(add,p,"add",id,2) and State.record(p,id).rank==2 and State.record(p,id).points==20 and p.inventory[State.STONE]==1 and State.material_quantity(State.inspect(p),"stones",1)==1 and State.material_quantity(State.inspect(p),"stones",2)==0,"actual +2 contribution60, retains 20 points, not old +1"):finish();return
	if not ck(apply(add,p,"add",id,1) and State.record(p,id).rank==2 and State.record(p,id).points==40 and not p.inventory.has(State.STONE) and not State.inspect(p).has(State.GRADE_SUPPLY),"old +1 gives exact20, optional higher ledger removed when empty"):finish();return
	if not ck(buy_open(add,p,11) and State.material_quantity(State.inspect(p),"stones",11)==1 and p.inventory[State.STONE]==1,"actual +11 pack opens one same-ID but grade11 stone"):finish();return
	var first_offer=add.quote(p,"add",id,11)
	if not ck(first_offer.ok and first_offer.piece.rank==11 and first_offer.piece.points==100 and first_offer.points_added==72000 and first_offer.overflow==0 and add.commit(p,first_offer.token,saved).ok,"actual cross-nine-rank cumulative progress with exact retained remainder"):finish();return
	if not ck(buy_open(add,p,11),"second purchased +11 source material"):finish();return
	var second=add.quote(p,"add",id,11);old=p.duplicate(true)
	ck(second.ok and second.piece.rank==12 and second.piece.points==0 and second.overflow==100 and second.message.contains("舍弃100剩余点"),"terminal explicit 100 overflow disclosure")
	add.cancel();ck(not add.commit(p,second.token,saved).ok and p==old,"cancel must preserve terminal overfill material")
	second=add.quote(p,"add",id,11)
	ck(second.ok and not add.commit(p,second.token,func(_p):return {"ok":false}).ok and p==old,"failed write keeps generic stock and grade11 receipt")
	second=add.quote(p,"add",id,11)
	if not ck(second.ok and add.commit(p,second.token,saved).ok and State.record(p,id).rank==12 and State.record(p,id).points==0 and State.record(p,id).uid==1 and p.inventory[id]==2 and not p.inventory.has(State.STONE) and not State.inspect(p).has(State.GRADE_SUPPLY),"actual capped +12, independent physical UID and ordinary spare"):finish();return
	ck(buy_open(add,p,1) and not add.preview(p,"add",id,1).ok and State.material_quantity(State.inspect(p),"stones",1)==1,"even real paid stone cannot push past +12")
	var f=Forge.new();var q=Qual.new().setup(b.quality_source);var repair_service=preload("res://game/durability_smith.gd").new();var rp_ready=repair_service.setup(src);var rp=repair_service.quote(p,"normal",id);if not ck(q.preview(p,"mend",id).code=="wear" and rp_ready and rp.ok and repair_service.commit(p,rp.token,saved).ok,"pay real repair before changing +12 gear quality"):finish();return
	var m=State.record(p,id).duplicate(true)
	if not ck(f.load_local(src).ok and forge(f,p,Forge.STONE) and forge(f,p,id) and Gear.worn(p,"wrist")==level_dest and State.record(p,level_dest)==m and p.inventory[id]==1 and smith(q,p,"buy") and smith(q,p,"mend",level_dest) and Gear.worn(p,"wrist")==grade_dest and State.record(p,grade_dest)==m,"actual high level and quality preserve +12, dual gems and wear"):finish();return
	var cold=Disk.read_json("user://high-armor-fixture.json").value;var sim=Sim.new().setup(b);sim.start(cold,321);var after=sim.units.hero1
	ck(State.valid_material(cold,State.inspect(cold)) and Gear.worn(cold,"wrist")==grade_dest and JSON.parse_string(JSON.stringify(State.record(cold,grade_dest)))==JSON.parse_string(JSON.stringify(m)) and after.atk>base.atk and after.max_mp==base.max_mp and XP.capture(cold,b,true).raw_percent==10 and sim.units.hero2.atk==before.units.hero2.atk,"actual cold +12 gains, original gems/companion/legacy material preserved")
	# Source-only second fixture: one missing high rank leaves lower ordinary
	# source usable but refuses this enhanced piece and its migration.
	var fixture=ProjectSettings.globalize_path("user://partial_addition")
	for rels in Src.Paths+[["ini","EquipConvert.ini"],["ini","EquipImprove.dat"]]:
		var rel="/".join(rels);var dest=fixture.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(src.path_join(rel),dest)==OK,"isolated copy "+rel)
	var path=fixture.path_join("ini/ItemAdd.ini");var raw=FileAccess.get_file_as_bytes(path);var file_lines=raw.get_string_from_ascii().split("\n",false);var out=PackedStringArray();var removed=0
	for l in file_lines:
		var fields=l.strip_edges().replace("\t"," ").split(" ",false)
		if fields.size()==15 and fields[0]=="121070" and fields[1]=="12":removed+=1
		else:out.append(l)
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string("\n".join(out));file.close()
	var partial=Src.new()
	ck(removed==1 and partial.load_local(fixture) and partial.has(grade_dest) and partial.row(grade_dest).bonus.size()==11 and partial.supports_piece(grade_dest,m)==false and partial.supports_piece(grade_dest,{"rank":11,"points":0}) and partial.transfer_issue(cold,grade_dest,"121073")!="","missing single actual +12 row preserves lower ranks but blocks high state and transfer")
	print("ADDITION_TWELVE_RESULT ",JSON.stringify({"fixture_level":130,"uid":m.uid,"final":grade_dest,"rank":m.rank,"overflow":100,"marked_attack_before":base.atk,"attack_after":after.atk,"original_value":facts.row(grade_dest).bonus["12"],"legacy_stock":State.material_quantity(State.inspect(cold),"stones",1),"gold":cold.gold}))
	finish()
