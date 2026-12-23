extends SceneTree
const Robe=preload("res://game/local_robe.gd")
const Shop=preload("res://game/robe_shop.gd")
const Loadout=preload("res://game/local_loadout.gd")
var passed=0;var failed=[]
func ck(ok,label):
	if ok:passed+=1
	else:failed.append(label)
func _initialize():call_deferred("run")
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var dir=OS.get_environment("HOME")
	if not dir.get_file().begins_with("kx-robe-check-") or not src.is_absolute_path():quit(2);return
	var a=Loadout.new()
	if not a.load_local(src) or a.rows.size()!=200:printerr("need source tables");quit(2);return
	# All mutations here belong only to synthetic in-memory fixtures; no player file is read or written.
	var shop=Shop.new();ck(shop.load_local(src).ok,"source loaded")
	var p={"gold":100,"level":13,"inventory":{"131000":1,"132000":1,"131010":1,"181000":1},"created_role":{"version":1,"leader":0,"school_id":1,"avatar":"player_0001","starter_type":"402700","name":"试衣"}}
	var nop=func(_c):return {"ok":true}
	var legacy=p.duplicate(true);legacy.erase("created_role");var alone=legacy.duplicate(true)
	ck(not shop.quote(legacy,"131000").ok and not a.change(legacy,"131000",false,nop).ok and legacy==alone,"old demo shows, cannot buy, wear or gain")
	var foreign=p.duplicate(true);foreign[Robe.KEY]={"robe":"132000"}
	ck(a.stats(foreign,100,100)==[100,100] and a.worn(foreign,"robe")=="" and not a.change(foreign,"131000",false,nop).ok,"foreign injected wear rejected; bad slot not overwritten")
	var high=p.duplicate(true);high[Robe.KEY]={"robe":"131010"}
	ck(a.stats(high,100,100)==[100,100] and not a.change(p,"131010",false,nop).ok,"owned higher requirement not active")
	var bad=p.duplicate(true);bad.created_role.school_id=1.25;bad[Robe.KEY]={"robe":"131000"}
	ck(not shop.quote(bad,"131000").ok and a.worn(bad,"robe")=="" and a.stats(bad,100,100)==[100,100],"ambiguous identity never produces buff")
	ck(a.change(p,"131000",false,nop).ok and a.change(p,"181000",false,nop).ok and a.stats(p,122,100)==[137,100],"combined percent once (3+2) and flat (5+4) of robe+shoes")
	var template=p.duplicate(true);template.erase(Robe.KEY)
	for k in range(1,7):
		for sex in range(2):
			var z=template.duplicate(true);var id=str(k+130)+"000";z.created_role.school_id=k;z.created_role.starter_type=Robe.Role.TYPE_BY_SCHOOL[k];z.created_role.leader=sex;z.created_role.avatar=Robe.Role.AVATARS[sex];z.inventory[id]=1
			ck(shop.quote(z,id).ok and a.change(z,id,false,nop).ok and a.stats(z,100,70)==[108,70],"allowed source role/sex "+str(k)+"/"+str(sex))
	var root_copy=dir.path_join("sources")
	DirAccess.make_dir_recursive_absolute(root_copy.path_join("ini/sdb_tsv"))
	for s in a.robe.sources:
		if DirAccess.copy_absolute(s[0],root_copy.path_join("/".join(s[4])))!=OK:quit(2);return
	var staged=Shop.new();staged.load_local(root_copy);var preview=staged.quote(template,"131000")
	var path=root_copy+"/ini/sdb_tsv/ItemType.tsv"
	var cells=FileAccess.get_file_as_string(path).split("\n");var head=cells[0].strip_edges().trim_prefix("\uFEFF").split("\t")
	for i in range(1,cells.size()):
		if cells[i].begins_with("131000\t"):
			var row=cells[i].split("\t");row[head.find("ucRequiredSex")]="1";cells[i]="\t".join(row)
		elif cells[i].begins_with("132000\t"):
			var row=cells[i].split("\t");row[head.find("ucRequiredProfession")]="1";cells[i]="\t".join(row)
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string("\n".join(cells));f.close()
	ck(not staged.commit(template,preview.quote.token,nop).ok and template.gold==100,"same-length source changed after quote")
	ck(staged.load_local(root_copy).ok and staged.items["132000"].reason!="" and not staged.quote(template,"131000").ok,"mismatched category blocks and male-only restriction denies female")
	var male=template.duplicate(true);male.created_role.leader=1;male.created_role.avatar="player_0003"
	ck(staged.quote(male,"131000").ok,"same changed male-only row allows male")
	DirAccess.remove_absolute(root_copy+"/ini/EquipmentName.ini")
	ck(not staged.load_local(root_copy).ok and staged.ids.is_empty() and not staged.quote(male,"131000").ok,"missing proof clears rows")
	print("ROBE_GUARD ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
