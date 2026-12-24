extends SceneTree
const Pair=preload("res://game/paired_reserve.gd")
const Add=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Wear=preload("res://game/durability_source.gd")
const Book=preload("res://rules/rule_book.gd")
const Store=preload("res://app/persistence.gd")
var count=0
var errors=[]
var writes=0
func test(ok:bool,name:String):count+=1;print("PAIR_CHECK ",name," ",ok);if not ok:errors.append(name)
func _initialize():call_deferred("run")
func write_ok(_c):writes+=1;return {"ok":true}
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var home=OS.get_environment("HOME");var oldfile=OS.get_environment("KX_M64_USERDIR").path_join("slot-01.json")
	if not home.get_file().begins_with("kx-paired-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not src.is_absolute_path() or not FileAccess.file_exists(oldfile):quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(oldfile)).profile
	# Read a subset of legitimate local tables into an isolated test tree. Never change the actual client or slot.
	var db=Wear.DB.new();db.root_path=src;var dir=ProjectSettings.globalize_path("user://same-version")
	for parts in Wear.FILES:
		var target=dir.path_join("/".join(parts));DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		if DirAccess.copy_absolute(db._safe_file(parts),target)!=OK:quit(3);return
	var b=Book.new();b.setup();b.catalog={"items":Gear.read_external(dir).items}
	if not b.wear_source.load_local(dir):printerr("PAIR_GUARD ",b.wear_source.error);quit(4);return
	var ctrl=Pair.new()
	test(Pair.inspect(p).slots.is_empty() and not Pair.prepare(p,b,"take","140030").ok,"real source slot has no extra original ring")
	# Explicit synthetic stock only for adversarial checks; real purchase in separate host.
	p.inventory["140030"]=1;p.equipment_slots.ring="140030"
	test(not Pair.prepare(p,b,"take","140030").ok,"only primary cannot be cloned")
	p.inventory["140030"]=2
	var q=ctrl.quote(p,b,"take","140030");test(q.ok,"enough different physical copies")
	var snapshot=p.duplicate(true)
	test(not ctrl.confirm(p.duplicate(true),b,q.token,write_ok).ok and writes==0,"wrong live profile refused")
	test(not ctrl.confirm(p,b,q.token,func(_x):return {"ok":false}).ok and p==snapshot and writes==0,"failed persistence changes no quantities or UIDs")
	test(not ctrl.confirm(p,b,q.token,write_ok).ok,"single use quote cannot replay even after writer rejects")
	q=ctrl.quote(p,b,"take","140030");var blocked=FileAccess.open(Pair.LOCAL,FileAccess.WRITE);blocked.store_string('{"enabled":false}');blocked.close()
	test(not ctrl.confirm(p,b,q.token,write_ok).ok and p==snapshot and writes==0,"changed developer policy refuses already armed move")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Pair.LOCAL))
	q=ctrl.quote(p,b,"take","140030");test(ctrl.confirm(p,b,q.token,write_ok).ok and writes==1,"one physical move only")
	var x=Pair.inspect(p);var key=x.slots.ring
	test(p.inventory["140030"]==1 and x.pieces[key].uid!=Add.record(p,"140030").uid,"same ID distinct UID; spendable quantity excludes equipped secondary")
	var s=p.duplicate(true);s[Pair.KEY].pieces[key].uid=int(Add.record(p,"140030").uid)
	test(Pair.inspect(s).is_empty() and Pair.pairs(s,b.catalog.items).is_empty(),"UID alias cannot grant extra stats")
	s=p.duplicate(true);s[Pair.KEY].slots.ear=key
	test(Pair.inspect(s).is_empty(),"ring cannot be shared with ear slot")
	s=p.duplicate(true);s[Pair.KEY].pieces[key].wear=Add.wear_cap(b.catalog.items["140030"])
	test(Pair.pairs(s,b.catalog.items).is_empty(),"broken second item grants no stats")
	var baseline=Pair.prepare(p,b,"rest","",key);test(baseline.ok,"valid rest quote before drift")
	q=ctrl.quote(p,b,"rest","",key);var old=p.duplicate(true)
	var path=dir.path_join("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(path,FileAccess.READ_WRITE);var orig=f.get_8();f.seek(0);f.store_8(49 if orig!=49 else 48);f.close()
	test(not ctrl.confirm(p,b,q.token,write_ok).ok and p==old and writes==1,"changed original table rejects stale quote and preserves both holding locations")
	print("PAIR_GUARDS ",JSON.stringify({"checks":count,"errors":errors}));quit(0 if errors.is_empty() else 1)
