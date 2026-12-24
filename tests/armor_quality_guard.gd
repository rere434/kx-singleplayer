extends SceneTree
const Grade=preload("res://game/armor_grade_source.gd")
const Quality=preload("res://game/quality_smith.gd")
const ProofSource=preload("res://game/quality_source.gd")
const Gear=preload("res://game/accessory_catalog.gd")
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
	if not ok:bad.append(msg);printerr("ARMOR_QUALITY_FAIL ",msg)
func _initialize():call_deferred("run")
func put(path:String,bytes:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(bytes);f.close()
func qt(system,p,op:String,id:String,w:Callable)->bool:
	var a=system.quote(p,op,id);return a.ok and system.commit(p,a.token,w).ok
func stone(q,p,w:Callable)->bool:return qt(q,p,"buy","",w)
func inlay(s,p,op:String,id:String,w:Callable,gem:String="",hole:int=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,w).ok
func run():
	var h=OS.get_environment("HOME");var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-armor-quality-guard-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://grade_fixture")
	for rel in Grade.RELS:
		var path="/".join(rel);var target=src.path_join(path);DirAccess.make_dir_recursive_absolute(target.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(path),target)==OK,"temporary actual "+path)
	var raw=Grade.new()
	if not raw.load_local(src):printerr(raw.error);quit(3);return
	ck(raw.items.size()==200 and raw.edges.size()==160,"40 distinct 5-grade actual families")
	var families=0
	for id in raw.items:
		if not id.ends_with("0"):continue
		families+=1;var old=raw.items[id];var valid=true
		for rank in range(1,5):
			var target=str(int(id)+rank);var r=raw.items.get(target,{})
			if r.is_empty() or r.slot!=old.slot or r.name!=old.name or r.usRequiredLevel!=old.usRequiredLevel or r.get("school")!=old.get("school") or r.get("sex")!=old.get("sex") or r.stat!=old.stat or r.pct<old.pct or r.fixed<old.fixed or (r.pct==old.pct and r.fixed==old.fixed) or r.quality_rank!=rank or raw.edges.get(str(int(target)-1))!=target:valid=false;break
			old=r
		ck(valid,"original whole 0→4 "+id)
	ck(families==40 and not raw.items.has("420001") and not raw.items.has("201001"),"no high weapon or event cloak asserted")
	var baseline=Gear.read_external(src);var facts=ProofSource.new()
	if not baseline.ok or not facts.load_local(src,baseline.items):quit(3);return
	var q=Quality.new().setup(facts);var s=Socket.new();var repair=Repair.new();var f=Forge.new()
	if not s.setup(src) or not repair.setup(src) or not f.load_local(src).ok:printerr(s.facts.error,repair.facts.error,f.error);quit(4);return
	ck(f.armor_graded_routes.size()==120 and f.graded_routes.size()==44 and s.facts.armor_graded_items.size()==760 and repair.facts.armor_graded_items.size()==760,"all new grade forms support existing independent socket/repair+120 level edges")
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.armor.load_local(src)
	var role=Role.new();role.load_local(external);var grow=Growth.new().setup(b);var p=role.candidate(grow,1,0,"验证","adventure").profile
	var w=func(_p):return {"ok":true}
	var fail=func(_p):return {"ok":false}
	p.level=60;p.gold=20000;p.inventory={"131000":2,"132000":1,"181000":1,"161000":1}
	var robe="131000";var boot="181000";var belt="161000";var bad_robe="132000"
	ck(b.armor.rows.size()==800 and b.armor.change(p,robe,false,w).ok and b.armor.change(p,boot,false,w).ok and b.armor.change(p,belt,false,w).ok,"actual three physical worn slots")
	ck(stone(q,p,w) and not q.preview(p,"mend",bad_robe).ok and not q.preview(p,"mend","420001").ok,"foreign school or unimplemented high weapon refused despite bought stone")
	ck(inlay(s,p,"buy_drill","",w) and inlay(s,p,"open",robe,w) and inlay(s,p,"buy_gem","",w,"8001013") and inlay(s,p,"inlay",robe,w,"8001013") and inlay(s,p,"buy_drill2","",w) and inlay(s,p,"open2",robe,w) and inlay(s,p,"buy_gem","",w,"8001019") and inlay(s,p,"inlay",robe,w,"8001019",2),"two actual permitted gem effects before grade")
	p[State.KEY].pieces[robe].wear=40
	ck(q.preview(p,"mend",robe).code=="wear" and qt(repair,p,"normal",robe,w),"native full durability needed before improving robe")
	var mark=State.record(p,robe).duplicate(true);var quote=q.quote(p,"mend",robe);var old=p.duplicate(true)
	ck(quote.ok and not q.commit(p,quote.token,fail).ok and p==old,"failed upgrade writer retains stone, both gem sockets, loss and inventory")
	quote=q.quote(p,"mend",robe)
	ck(quote.ok and q.commit(p,quote.token,w).ok and State.record(p,"131001")==mark and p.inventory[robe]==1 and State.record(p,robe).is_empty() and b.armor.worn(p,"robe")=="131001","marked exact physical grade1, ordinary twin untouched")
	ck(facts.statline("131001")=="防御 +16% / +9" and s.facts.row("131001").gems.size()==15 and s.facts.row("181001").gems.size()==12 and not s.facts.compatible("181001","8001013"),"real new grade stat and gem slot restrictions")
	var occupied=p.duplicate(true);occupied.inventory["131002"]=1;occupied.armor_worn_v1.robe="131002"
	ck(stone(q,occupied,w) and not q.preview(occupied,"mend","131001").ok,"new marked grade cannot silently replace a worn target ordinary duplicate")
	occupied=p.duplicate(true);occupied.inventory["131011"]=1;occupied.armor_worn_v1.robe="131011"
	ck(not f.preview(occupied,"131001").ok,"same-grade level transfer cannot overwrite currently worn ordinary target")
	var twin=p.duplicate(true);twin.inventory["131002"]=1;twin[State.KEY].pieces["131002"]={"uid":int(twin[State.KEY].next),"rank":0,"points":0,"wear":5};twin[State.KEY].next+=1
	ck(stone(q,twin,w) and not q.preview(twin,"mend","131001").ok,"already marked target never merges two physical items")
	var broken=p.duplicate(true);broken[State.KEY].pieces["131001"].wear=State.wear_cap(raw.items["131001"])
	ck(stone(q,broken,w) and not q.preview(broken,"mend","131001").ok and not f.preview(broken,"131001").ok and not s.preview(broken,"open2","131001").ok and repair.preview(broken,"normal","131001").ok==false,"zero-durability grade cannot upgrade, inlay, or normal repair")
	var invalid=p.duplicate(true);invalid.inventory["132001"]=1
	ck(stone(q,invalid,w) and not q.preview(invalid,"mend","132001").ok and not f.preview(invalid,"132001").ok and not s.preview(invalid,"open","132001").ok,"foreign grade identity protected in all services")
	var next=f.quote(p,"131001");old=p.duplicate(true)
	ck(next.ok and not f.commit(p,next.token,fail).ok and p==old,"failed keeping grade and original two stones")
	next=f.quote(p,"131001")
	ck(next.ok and f.commit(p,next.token,w).ok and b.armor.worn(p,"robe")=="131011" and State.record(p,"131011")==mark and p.inventory[robe]==1,"same grade actual new level, history/gems retained")
	var sim=Sim.new().setup(b);sim.start(p,912);var plain=p.duplicate(true);plain[State.KEY].pieces["131011"].socket.gem="";plain[State.KEY].pieces["131011"].socket.gem2=""
	var bare=Sim.new().setup(b);bare.start(plain,912)
	ck(sim.units.hero1.max_hp==bare.units.hero1.max_hp+500 and sim.units.hero1.max_mp==bare.units.hero1.max_mp+250 and sim.units.hero2.max_hp==bare.units.hero2.max_hp,"marked graded robe actual own two gems no other character")
	# Complete one distinct source family to grade4, unmarked, no artificial stat gain on ordinary sibling.
	for rank in 4:
		var source=str(int(boot)+rank);var target=str(int(source)+1)
		ck(stone(q,p,w) and qt(q,p,"mend",source,w) and b.armor.worn(p,"boots")==target and b.armor.rows[target].quality_rank==rank+1,"complete original boot grade "+str(rank+1))
	ck(stone(q,p,w) and not q.preview(p,"mend","181004").ok and p.inventory[ProofSource.STONE]==1,"max grade cannot consume another white stone")
	var rv=RobeVendor.new();var av=BootVendor.new();var rs=Sale.new()
	ck(rv.load_local(src).ok and av.load_local(src).ok and rv.ids.size()==24 and av.ids.size()==16 and not rv.items.has("131011") and not av.items.has("181004") and rv.armor.worn(p,"robe")=="131011" and av.armor.worn(p,"boots")=="181004","white-only original shelves while grade instances wearable")
	ck(rs.setup(src,rv).ok and not rs.preview(p,"131011",1).ok and not rv.quote(p,"131001").ok and not av.quote(p,"181001").ok,"no high-grade buyback or grade sale from ordinary shops")
	var table=src.path_join("ini/EquipImprove.dat");var original=FileAccess.get_file_as_bytes(table);var changed=original.duplicate();var duplicate=""
	for l in original.get_string_from_ascii().split("\n",false):
		if l.begins_with("131001 "):duplicate=l.strip_edges()
	ck(not duplicate.is_empty(),"actual original independent registry row found")
	changed.append_array(("\n"+duplicate+"\n").to_utf8_buffer());put(table,changed)
	ck(not raw.current(true) and not facts.armor_grade.current(true) and not s.facts.item_current("131011",true) and not q.preview(p,"mend","131011").ok,"changed original proof cannot silently continue old grade upgrade")
	var reopened=Grade.new();ck(reopened.load_local(src) and reopened.items.size()==195 and reopened.edges.size()==156 and not reopened.items.has("131001") and reopened.items.has("181004"),"duplicate family rejects only original affected five forms, other grade families survive")
	put(table,original);ck(reopened.load_local(src) and reopened.items.size()==200,"restore actual source proof")
	# Corrupt grade4 convert pair only affects those alternate families, not unrelated clothing.
	var conv=src.path_join("ini/EquipConvert.ini");original=FileAccess.get_file_as_bytes(conv);changed=original.duplicate();changed.append_array("\n181004 180004\n".to_utf8_buffer());put(conv,changed)
	ck(reopened.load_local(src) and not reopened.items.has("181004") and not reopened.items.has("180004") and reopened.items.has("131004"),"duplicate grade conversion cannot invalidate unrelated robes or add a guessed shoe edge")
	print("ARMOR_QUALITY_GUARD ",JSON.stringify({"checks":n,"errors":bad,"families":families,"grade_edges":160,"keep_grade_edges":120}));quit(0 if bad.is_empty() else 1)
