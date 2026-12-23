extends SceneTree
const Forge=preload("res://game/equipment_forge.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Book=preload("res://rules/rule_book.gd")
var bad=[];var n=0
func ck(ok:bool,what:String)->void:
	n+=1
	if not ok:bad.append(what);printerr("FORGE_GUARD_FAIL ",what)
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME").simplify_path()
	var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-forge-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var root_=ProjectSettings.globalize_path("user://source_fixture")
	var role=Role.new();role.load_local(external);var book=Book.new();book.setup();var grow=Growth.new().setup(book)
	var p=role.candidate(grow,1,0,"验锻").profile;p.level=15;p.gold=1000;p.inventory["121000"]=3
	var writer=func(_p):return {"ok":true}
	for rel in Forge.RELS:
		var f="/".join(rel);var target=root_.path_join(f);DirAccess.make_dir_recursive_absolute(target.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(f),target)==OK,"only declared plain source fixture copied "+f)
	var f=Forge.new();var load_result=f.load_local(root_)
	if not load_result.ok:printerr(load_result);quit(3);return
	ck(f.routes.size()==23 and f.routes.keys().all(func(k):return f.goods[k].level<f.goods[f.routes[k]].level and f.goods[f.routes[k]].level<70),"23 exact sub70 edges")
	var q=f.quote(p,"121000");var before=p.duplicate(true)
	ck(q.ok and q.fee==40 and not q.wear_replaced,"valid detached item quote")
	ck(not f.commit(p.duplicate(true),q.token,writer).ok and p==before,"different bound profile rejected")
	p.gold-=1
	ck(not f.commit(p,q.token,writer).ok and p.pets==before.pets and p.inventory==before.inventory,"wallet change invalidates prior quote")
	var table=root_.path_join("ini/EquipImprove.dat");var bytes=FileAccess.get_file_as_bytes(table)
	var original_line=""
	for ln in bytes.get_string_from_ascii().split("\n",false):
		if ln.begins_with("121000 "):original_line=ln.strip_edges()
	q=f.quote(p,"121000");before=p.duplicate(true)
	var stream=FileAccess.open(table,FileAccess.READ_WRITE);stream.seek_end();stream.store_string("\n"+original_line+"\n");stream.close()
	ck(q.ok and not f.commit(p,q.token,writer).ok and p==before,"changed source invalidates quote, no inventory/cash effects")
	var reopened=Forge.new();var r=reopened.load_local(root_)
	ck(r.ok and not reopened.routes.has("121000") and reopened.routes.has("181000"),"duplicate EquipImprove source ID closes only affected edge")
	stream=FileAccess.open(table,FileAccess.WRITE);stream.store_buffer(bytes);stream.close()
	f=Forge.new();ck(f.load_local(root_).ok,"restore exact plain fixture")
	p.inventory["121010"]=999999;ck(not f.quote(p,"121000").ok,"target stack limit blocks without changing scrap")
	p.inventory.erase("121010");p.inventory["121000"]=0.5;ck(not f.quote(p,"121000").ok,"fractional raw stock rejected")
	p.inventory["121000"]=2
	var h=FileAccess.open(Forge.LOCAL,FileAccess.WRITE);h.store_string('{"fee_overrides":{"121000":7}}');h.close()
	ck(not f.current() and f.load_local(root_).ok and f.fee("121000")==7,"explicit local fee affects only new verified quote")
	q=f.quote(p,"121000");var old_cash=int(p.gold)
	ck(q.ok and f.commit(p,q.token,writer).ok and int(p.gold)==old_cash-7 and int(p.inventory["121000"])==1 and int(p.inventory["121010"])==1,"standalone fixture proves non-worn upgrade stays in backpack")
	ck(not p.get("equipment_slots",{}).has("wrist"),"never autoequip an unworn piece")
	h=FileAccess.open(Forge.LOCAL,FileAccess.WRITE);h.store_string('{"fee_overrides":{"999990":7}}');h.close();ck(not f.load_local(root_).ok,"cannot invent edge via override")
	h=FileAccess.open(Forge.LOCAL,FileAccess.WRITE);h.store_string('{"enabled":false}');h.close();ck(not f.load_local(root_).ok,"explicit opt-out stops upgrade")
	h=FileAccess.open(Forge.LOCAL,FileAccess.WRITE);h.store_string('{"fee_percent":0.5}');h.close();ck(not f.load_local(root_).ok,"nonintegral fee policy blocked")
	print("EQUIPMENT_FORGE_GUARD ",JSON.stringify({"checks":n,"errors":bad}));quit(0 if bad.is_empty() else 1)
