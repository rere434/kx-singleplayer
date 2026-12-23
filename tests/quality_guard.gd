extends SceneTree
const Facts=preload("res://game/quality_source.gd")
const Smith=preload("res://game/quality_smith.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Book=preload("res://rules/rule_book.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var bad=[];var n=0
func ck(ok:bool,what:String)->void:
	n+=1
	if not ok:bad.append(what);printerr("QUALITY_GUARD_FAIL ",what)
func _initialize():call_deferred("run")
func write(p:String,x:PackedByteArray)->void:
	var h=FileAccess.open(p,FileAccess.WRITE);h.store_buffer(x);h.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-quality-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var sandbox=ProjectSettings.globalize_path("user://source_fixture")
	for pair in Facts.FILES:
		var rel="/".join(pair);var fn=sandbox.path_join(rel);DirAccess.make_dir_recursive_absolute(fn.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),fn)==OK,"plain fixture copied "+rel)
	var b=Book.new();b.setup();b.load_accessories(sandbox)
	var facts=Facts.new()
	if not ck0(facts.load_local(sandbox,b.catalog.items) and facts.items.size()==85 and facts.edges.size()==68,"verified all eligible item rows and rank edges"):return
	var role=Role.new();role.load_local(external);var grow=Growth.new().setup(b);var p=role.candidate(grow,1,0,"验品").profile
	# Unit fixture inventory (not a gameplay acquisition claim); normal earnings are in quality_host.gd.
	p.level=50;p.gold=300;p.inventory={"120000":1,Facts.STONE:4};var sys=Smith.new().setup(facts);var writer=func(_p):return {"ok":true}
	for ix in 4:
		var id=str(120000+ix);var q=sys.quote(p,"mend",id)
		if not ck0(q.ok and q.dest==str(120001+ix) and sys.commit(p,q.token,writer).ok,"valid consecutive step "+str(ix)):return
	var before=p.duplicate(true)
	ck(p.inventory=={"120004":1} and p.gold==300 and Gear.worn(p,"wrist")=="" and not sys.quote(p,"mend","120004").ok and p==before,"maxed unworn item stays unworn; no fifth step")
	p.inventory[Facts.STONE]=1;p.inventory["121000"]=2;p.item_locks={"121000":true};ck(not sys.quote(p,"mend","121000").ok,"unknown lock denies without consumption");p.erase("item_locks")
	p.inventory["121001"]=999999;ck(not sys.quote(p,"mend","121000").ok,"overflow blocked");p.inventory.erase("121001");p.inventory["121000"]=0.5;ck(not sys.quote(p,"mend","121000").ok,"fractional stock blocked");p.inventory["121000"]=2
	var q=sys.quote(p,"mend","121000");var other=p.duplicate(true)
	ck(q.ok and not sys.commit(other,q.token,writer).ok and p==other,"other slot identity cannot spend receipt")
	p.gold-=1;before=p.duplicate(true);ck(not sys.commit(p,q.token,writer).ok and p==before,"wallet changed; confirm leaves all else unchanged")
	q=sys.quote(p,"mend","121000");var path=sandbox.path_join("ini/EquipImprove.dat");var orig=FileAccess.get_file_as_bytes(path);var line=""
	for ln in orig.get_string_from_ascii().split("\n",false):
		if ln.begins_with("121001 "):line=ln.strip_edges();break
	var changed=orig.duplicate();changed.append_array(("\n"+line+"\n").to_ascii_buffer());write(path,changed)
	ck(q.ok and not line.is_empty() and not sys.commit(p,q.token,writer).ok and p==before,"changed source denies already shown transaction")
	ck(facts.load_local(sandbox,b.catalog.items) and not facts.edges.has("121000") and facts.edges.has("120000") and facts.edges.size()==64,"duplicate row disables only four steps of affected family")
	write(path,orig);ck(facts.load_local(sandbox,b.catalog.items),"fixture restored")
	write(Smith.LOCAL,'{"enabled":false}'.to_utf8_buffer());ck(not sys.quote(p,"buy").ok and not Smith.new().setup(facts).quote(p,"mend","121000").ok,"new or old UI with disabled policy never spends")
	write(Smith.LOCAL,'{"stone_silver":0}'.to_utf8_buffer());ck(Smith.read_policy().is_empty(),"invalid silver override, no free material")
	write(Smith.LOCAL,'{"stone_silver":88}'.to_utf8_buffer());sys=Smith.new().setup(facts);q=sys.quote(p,"buy");ck(q.ok and q.fee==88 and sys.commit(p,q.token,writer).ok and int(p.gold)==211,"optional local silver price honored as silver only")
	var forge=preload("res://game/equipment_forge.gd").new();forge.load_local(external);ck(not forge.routes.has("120004") and forge.target("120004")=="120014" and forge.quote(p,"120004").get("dest","")=="120014","new level forging preserves rank4 without white downcast")
	path=sandbox.path_join("ini/EquipConvert.ini");orig=FileAccess.get_file_as_bytes(path)
	write(path,orig.get_string_from_ascii().replace("Quality=4","Quality=3").to_ascii_buffer())
	ck(not facts.load_local(sandbox,b.catalog.items) and facts.edges.is_empty(),"missing independent grade cap rejects all edges")
	print("QUALITY_GUARD ",JSON.stringify({"checks":n,"errors":bad}));quit(0 if bad.is_empty() else 1)
func ck0(ok:bool,msg:String)->bool:
	ck(ok,msg)
	if not ok:quit(3)
	return ok
