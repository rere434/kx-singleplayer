extends "res://tests/equipment_forge_guard.gd"
const Down=preload("res://game/equipment_downgrade.gd")
const Weapon=preload("res://game/weapon_socket_source.gd")
const Q=preload("res://game/quality_source.gd")
const Mark=preload("res://game/addition_state.gd")
var writes=0
func writer(_p)->Dictionary:writes+=1;return {"ok":true}
func run():
	var h=OS.get_environment("HOME")
	var srcroot=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):srcroot=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-verified-equip-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not srcroot.is_absolute_path():quit(2);return
	var db=Forge.Db.new();db.root_path=srcroot
	var path=ProjectSettings.globalize_path("user://private-original-subset")
	# Copy exact approved tables, never edit the supplied tree.
	var paths=Down.Source.FILES.duplicate()
	for r in Forge.RELS+[["ini","EquipConvert.ini"],["ini","WeaponSkillName.ini"],["ini","WeaponSkillLevelExp.dat"],["ini","ItemAdd.ini"],["ini","ItemAdditionExp.ini"],["ini","ItemAdditionLimit.ini"]]:
		if "/".join(r) not in paths:paths.append("/".join(r))
	for rel in paths:
		var file=path.path_join(rel);var original=db._safe_file(Array(rel.split("/")))
		DirAccess.make_dir_recursive_absolute(file.get_base_dir())
		if original=="" or DirAccess.copy_absolute(original,file)!=OK:printerr("private fixture missing ",rel);quit(3);return
	var b=Book.new();b.setup();b.load_accessories(path);b.load_quality(path);b.armor.load_local(path)
	if not b.socket_source.load_local(path) or not b.wear_source.load_local(path) or not b.addition_source.load_local(path,b.quality_source):printerr("could not compile real catalog");quit(4);return
	var stand=Forge.new();var fast=Forge.new()
	var sc=stand.load_local(path);var fc=fast.load_local(path,b)
	ck(sc==fc and sc.ok and stand.goods==fast.goods and stand.routes==fast.routes and stand.advanced_routes==fast.advanced_routes and stand.graded_routes==fast.graded_routes and stand.paired_levels==fast.paired_levels and stand.weapon_graded_routes==fast.weapon_graded_routes and stand.armor_graded_routes==fast.armor_graded_routes,"independent parser and optimized reader return identical routes, prices and stats")
	ck(fast.admitted=={"armor":true,"robe":true,"weapon":true,"quality":true},"all four checked consumers admitted")
	var first=b.armor.armor.rows.values()[0].duplicate(true);var isolated=fast.armor.rows[first.id];isolated.name="QA isolation"
	ck(b.armor.armor.rows[first.id].name==first.name and fast.weapon_source.service==null and fast.weapon_source.key.is_empty(),"no shared mutable merchant rows or avatar weapon service")
	isolated.name=first.name
	var d=Down.new();var dd=Down.new()
	ck(d.setup(path,b) and not d.reused_lower and dd.setup(path,b) and dd.reused_lower and dd.routes==d.routes and d.routes.size()==1054,"1054 proven reversible descents, cold and warm independent")
	ck(not Down.Source.new().try_copy(b.lower_window_source,srcroot) and not Forge.Cached.quality(Q.new(),b.quality_source,srcroot) and not Forge.Cached.weapon(Weapon.new(),b.socket_source,srcroot),"identical content at a different root not borrowed")
	# Content-only drift in an otherwise identical file. reference duplicated into our sandbox
	# solely to preserve the exact old mtime, just like some file copy tools.
	var target=path.path_join("ini/WeaponSkillLevelExp.dat");var copy=path.path_join("mtime-reference")
	if DirAccess.copy_absolute(target,copy)!=OK or OS.execute("touch",["-r",target,copy])!=0:quit(5);return
	var edit=FileAccess.open(target,FileAccess.READ_WRITE);var old=edit.get_8();edit.seek(0);edit.store_8(49 if old!=49 else 48);edit.close()
	if OS.execute("touch",["-r",copy,target])!=0:quit(5);return
	ck(b.socket_source.weapon_source.grade_source.current(false) and not b.socket_source.weapon_source.grade_source.current(true) and not Forge.Cached.weapon(Weapon.new(),b.socket_source,path),"same size/mtime altered nested weapon proof is rejected")
	var dbf=b.quality_source.armor_grade;var oldroot=dbf.root;dbf.root=srcroot
	ck(not Forge.Cached.quality(Q.new(),b.quality_source,path),"reject wrong root in child armor proof");dbf.root=oldroot
	var role=Role.new();role.load_local(srcroot);var p=role.candidate(Growth.new().setup(b),1,0,"装备校验").profile;p.level=80;p.gold=1000
	p.inventory["121000"]=1;p[Mark.KEY]=Mark.initial();p[Mark.KEY].next=2;p[Mark.KEY].pieces["121000"]={"uid":1,"rank":1,"points":0}
	var marked=fast.quote(p,"121000");var prior=p.duplicate(true)
	ck(marked.ok and fast.transfer_cache.get("res://game/addition_source.gd")==b.addition_source,"live marked source and destination admitted with independently held original improvement")
	var af=FileAccess.open(path.path_join("ini/ItemAdd.ini"),FileAccess.READ_WRITE);af.seek_end();af.store_string("\n;QA fixture changed between consent and pay\n");af.close()
	ck(fast.current(true) and not fast.commit(p,marked.token,writer).ok and is_same(fast.transfer_cache["res://game/addition_source.gd"],b.addition_source) and writes==0 and p==prior,"pin already armed nested proof: even an unrelated original file edit cannot rebase a checkout")
	var q=fast.quote(p,Forge.STONE);var p0=p.duplicate(true)
	var slot=preload("res://app/persistence.gd").slot_path(6)
	var out=FileAccess.open(slot,FileAccess.WRITE);out.store_string("{}");out.close();var revision=FileAccess.get_sha256(slot)
	out=FileAccess.open(slot,FileAccess.WRITE);out.store_string("{ }");out.close()
	var seen=[]
	var r=fast.commit(p,q.token,func(c):var result=preload("res://app/persistence.gd").write_json_if_sha(slot,c,revision);seen.append(result.get("code",""));return result)
	ck(not r.ok and seen==["conflict"] and p==p0 and FileAccess.get_file_as_string(slot)=="{ }","real on-disk changed-revision writer rejects cached checkout; no overwrite")
	q=fast.quote(p,Forge.STONE)
	ck(q.ok,"actual strong-stone checkout armed")
	var orig_src=path.path_join("ini/shop.dat");var reference=path.path_join("mtime-reference-2")
	if DirAccess.copy_absolute(orig_src,reference)!=OK or OS.execute("touch",["-r",orig_src,reference])!=0:quit(5);return
	edit=FileAccess.open(orig_src,FileAccess.READ_WRITE);old=edit.get_8();edit.seek(0);edit.store_8(49 if old!=49 else 48);edit.close()
	if OS.execute("touch",["-r",reference,orig_src])!=0:quit(5);return
	ck(fast.current() and not fast.current(true) and not fast.commit(p,q.token,writer).ok and p==p0 and writes==0,"cached service: purchased item never written after original table bytes drift")
	ck(not Down.Source.new().try_copy(b.lower_window_source,path),"warm downgrade rejects same-size same-time change in a different own input")
	print("EQUIP_REUSE_PROOF ",JSON.stringify({"checks":n,"errors":bad}));quit(0 if bad.is_empty() else 1)
