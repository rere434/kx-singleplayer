extends SceneTree
const Smith=preload("res://game/durability_smith.gd")
const Src=preload("res://game/durability_source.gd")
const State=preload("res://game/addition_state.gd")
const Quality=preload("res://game/quality_smith.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var errors=[];var n=0
func ck(v:bool,msg:String):
	n+=1
	if not v:errors.append(msg);printerr("DURABILITY_FAIL ",msg)
func _initialize():call_deferred("run")
func transaction(s,p,op:String,id:String,writer:Callable)->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,writer).ok
func put(path:String,blob:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(blob);f.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-durability-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://durability_fixture")
	for parts in Src.FILES+[["ini","StrRes.ini"],["ini","EquipConvert.ini"],["ini","EquipImprove.dat"]]:
		var rel="/".join(parts);var dest=src.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"temporary copy "+rel)
	var s=Smith.new()
	if not s.setup(src):printerr(s.facts.error);quit(3);return
	ck(s.facts.items.size()==85 and s.facts.ore.id==State.GOLD_ORE and int(s.facts.items["121000"].max)==800,"actual 85 native raw caps and unique quality10 ore")
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_durability(src)
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(b);var p=role.candidate(g,1,0,"验修").profile
	p.level=50;p.gold=1000;p.inventory={"121000":2};p.equipment_slots={"wrist":"121000"}
	var writer=func(_p):return {"ok":true}
	var before=p.duplicate(true);var old_stats=Gear.apply_stats(p,b.catalog.items,[1000,100,200])
	ck(not p.has(State.KEY) and old_stats!=[1000,100,200],"old slot unmarked; no fabricated damage")
	var rr=Role.get_role(p);var snapshot={"result":"win","battle_id":"guard_win_1","units":[{"id":"hero1","side":"ally","source_type":"player","source_appearance":rr.avatar,"name":rr.name}]}
	var other=snapshot.duplicate(true);other.yuanying={"active":"yuan"}
	ck(Smith.settled(p,b,other)=="" and p==before,"end Yuan seat skips main equipment")
	other=snapshot.duplicate(true);other.units[0].source_type="yuan"
	ck(Smith.settled(p,b,other)=="" and p==before,"unproven substitution skips")
	other=snapshot.duplicate(true);other.result="loss"
	ck(Smith.settled(p,b,other)=="" and p==before,"loss does not wear")
	var separate=p.duplicate(true);ck(g.claim_reward(separate,snapshot,false).ok and State.record(separate,"121000").is_empty(),"nonordinary reward does not charge equipped wear")
	var r=g.claim_reward(p,snapshot,true);var mark=State.record(p,"121000")
	ck(r.ok and r.message.contains("耐久") and mark.wear==10 and p.inventory["121000"]==2,"one default displayed point per effective ordinary victory")
	before=p.duplicate(true);ck(not g.claim_reward(p,snapshot,true).ok and p==before,"receipt replay cannot charge twice")
	ck(Gear.apply_stats(p,b.catalog.items,[1000,100,200])==old_stats,"nonzero wear has no hidden stat scaling")
	p.inventory["8003013"]=1;var improve=Quality.new().setup(b.quality_source);var rejected=improve.quote(p,"mend","121000");ck(rejected.code=="wear" and transaction(s,p,"normal","121000",writer),"marked copy requires paid full repair, not pristine twin");var q=improve.quote(p,"mend","121000")
	ck(q.ok and improve.commit(p,q.token,writer).ok and State.wear_lost(p,"121001")==0 and State.record(p,"121001").uid==mark.uid and State.record(p,"121000").is_empty() and p.inventory["121000"]==1,"actual quality transition carries raw loss and UID, ordinary twin stays pristine")
	# Zero test deliberately sets a fixture, not the host's naturally worn game.
	p[State.KEY].pieces["121001"].wear=int(s.facts.items["121001"].max)
	ck(Gear.apply_stats(p,b.catalog.items,[1000,100,200])==[1000,100,200] and not g.equip(p,"121001").ok,"zero entire stat bonus, cannot re-wear")
	p.inventory["8003013"]=1;before=p.duplicate(true)
	ck(not improve.quote(p,"mend","121001").ok and p==before,"cannot launder broken durability through quality")
	ck(not s.quote(p,"normal","121001").ok and not s.quote(p,"special","121001").ok,"zero ordinary rejected, no free special")
	var fake=p.duplicate(true);fake.inventory[State.GOLD_ORE]=1
	ck(not s.quote(fake,"special","121001").ok,"unproven ore cannot pay")
	ck(transaction(s,p,"buy","",writer) and transaction(s,p,"special","121001",writer) and State.wear_lost(p,"121001")==0 and not p.inventory.has(State.GOLD_ORE) and State.record(p,"121001").uid==mark.uid,"verified gold ore repairs exactly same object")
	var white=p.duplicate(true)
	white[State.KEY].pieces["121001"].wear=0
	white[State.KEY].pieces["121000"]={"uid":white[State.KEY].next,"points":0,"rank":0,"wear":800}
	white[State.KEY].next+=1
	var wages=s.quote(white,"special","121000");var old_white=white.duplicate(true)
	ck(wages.ok and wages.cost==20 and wages.ore_count==0 and wages.grade_terms.grade==0 and not white.inventory.has(State.GOLD_ORE),"verified native grade zero owes earned wages only")
	var termfile=src.path_join("ini/StrRes.ini");var original_terms=FileAccess.get_file_as_bytes(termfile);var changed=original_terms.duplicate()
	changed.append_array("\n200563=contradictory duplicate\n".to_ascii_buffer());put(termfile,changed)
	ck(not s.commit(white,wages.token,writer).ok and white==old_white,"changed native grade prompt cannot silently remove the cost")
	var guarded=Smith.new();ck(guarded.setup(src) and not guarded.quote(white,"special","121000").ok,"duplicate threshold invalid; ordinary materials alone cannot admit a wage-only special repair")
	put(termfile,original_terms)
	ck(s.setup(src) and transaction(s,white,"special","121000",writer) and white.gold==old_white.gold-20 and not white.inventory.has(State.GOLD_ORE) and State.wear_lost(white,"121000")==0,"restored exact source admits wage-only confirmation exactly once")
	var invalid=p.duplicate(true);invalid[State.KEY].pieces["121001"].wear=-1
	ck(State.inspect(invalid).is_empty() and not s.quote(invalid,"buy").ok,"malformed raw loss rejected")
	q=s.quote(p,"buy");before=p.duplicate(true);var path=src.path_join("ini/sdb_tsv/ItemType.tsv");var raw=FileAccess.get_file_as_bytes(path);var altered=raw.duplicate();altered.append_array("\n1040039\tinvalid\n".to_utf8_buffer());put(path,altered)
	ck(q.ok and not s.commit(p,q.token,writer).ok and p==before,"changed original source refuses debit")
	ck(not s.setup(src) and not b.load_durability(src),"duplicate ore source closes service")
	put(path,raw);ck(s.setup(src) and b.load_durability(src),"original fixture restored")
	put(Smith.LOCAL,'{"wear_per_victory_raw":0}'.to_utf8_buffer());ck(Smith.settled(p,b,snapshot)=="" and p==before,"no future wear when configured zero; existing state not erased")
	put(Smith.LOCAL,'{"ore_silver":0}'.to_utf8_buffer());ck(Smith.settings().is_empty(),"illegal free ore price rejected")
	print("DURABILITY_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
