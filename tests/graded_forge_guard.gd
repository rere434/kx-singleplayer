extends SceneTree
const Forge=preload("res://game/equipment_forge.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var n=0;var bad=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:bad.append(msg);printerr("GRADED_FORGE_FAIL ",msg)
func _initialize():call_deferred("run")
func write(fn:String,blob:PackedByteArray):
	var f=FileAccess.open(fn,FileAccess.WRITE);f.store_buffer(blob);f.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-graded-forge-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var fixture=ProjectSettings.globalize_path("user://source_fixture")
	for parts in Forge.RELS+[["ini","EquipConvert.ini"]]:
		var rel="/".join(parts);var fn=fixture.path_join(rel);DirAccess.make_dir_recursive_absolute(fn.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),fn)==OK,"temporary copy "+rel)
	var src=Forge.new();var loaded=src.load_local(fixture)
	if not loaded.ok:printerr(loaded);quit(3);return
	ck(src.routes.size()==23 and src.graded_routes.size()==44,"independent white and grade graphs")
	var consistent=true
	for id in src.graded_routes:
		var target=src.target(id)
		consistent=consistent and id.right(1)==target.right(1) and src.goods[id].quality_rank==src.goods[target].quality_rank and src.goods[target].level>src.goods[id].level and int(target)==int(id)+10
	ck(consistent,"all grade edges maintain same rank and increase level")
	var role=Role.new();role.load_local(external);var book=Book.new();book.setup()
	var p=role.candidate(Growth.new().setup(book),1,0,"品锻").profile
	p.level=55;p.gold=10000;p.inventory={"121002":2,"121000":1};p.equipment_slots={"wrist":"121002"}
	var writer=func(_p):return {"ok":true}
	var q=src.quote(p,"121002");var before=p.duplicate(true)
	var table=fixture.path_join("ini/EquipConvert.ini");var raw=FileAccess.get_file_as_bytes(table)
	# This independent corroboration belongs to grade routes only, not original white proof.
	write(table,raw.get_string_from_ascii().replace("Quality=4","Quality=3").to_ascii_buffer())
	ck(q.ok and not src.commit(p,q.token,writer).ok and p==before,"altered grade proof after quote cannot spend or lower rank")
	ck(src.preview(p,"121000").ok,"unchanged white route remains valid while grade table changed")
	loaded=src.load_local(fixture);ck(loaded.ok and src.routes.size()==23 and src.graded_routes.is_empty() and not src.preview(p,"121002").ok,"reloaded absent grade proof cannot open a false grade edge")
	write(table,raw);src.load_local(fixture)
	ck(src.graded_routes.size()==44,"exact source restored")
	p.item_locks={"121002":true};ck(not src.quote(p,"121002").ok,"locked source closed");p.erase("item_locks")
	p.inventory["121012"]=999999;ck(not src.quote(p,"121002").ok,"max target inventory closed");p.inventory.erase("121012")
	q=src.quote(p,"121002");before=p.duplicate(true);p.gold-=1;ck(not src.commit(p,q.token,writer).ok and p.inventory==before.inventory and p.equipment_slots==before.equipment_slots,"cash changed, no consume")
	write(Forge.LOCAL,'{"grade_preserving":false}'.to_utf8_buffer())
	ck(src.load_local(fixture).ok and src.graded_routes.is_empty() and src.routes.size()==23 and not src.preview(p,"121002").ok and src.preview(p,"121000").ok,"explicit opt-out not white path")
	write(Forge.LOCAL,'{"fee_overrides":{"121002":77}}'.to_utf8_buffer());ck(src.load_local(fixture).ok and src.fee("121002")==77 and src.fee("121000")==40,"grade price override separated from white")
	q=src.quote(p,"121002");var cash=int(p.gold)
	ck(q.ok and src.commit(p,q.token,writer).ok and p.inventory.get("121002")==1 and p.inventory.get("121012")==1 and p.inventory.get("121000")==1 and p.equipment_slots.wrist=="121012" and int(p.gold)==cash-77,"only one of two grade2 originals consumed and same-rank worn change")
	write(Forge.LOCAL,'{"fee_overrides":{"121003":1,"121009":1}}'.to_utf8_buffer());ck(not src.load_local(fixture).ok,"unverified override cannot buy invalid rank")
	print("GRADED_FORGE_GUARD ",JSON.stringify({"checks":n,"errors":bad}));quit(0 if bad.is_empty() else 1)
