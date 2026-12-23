extends SceneTree
const Armor=preload("res://game/local_armor.gd")
const Shop=preload("res://game/armor_shop.gd")
var pass_n=0
var failed=[]
func ck(ok:bool,label:String):
	if ok:pass_n+=1
	else:failed.append(label)
func put(path:String,data:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(data);f.close()
func _initialize():call_deferred("run")
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var home=OS.get_environment("HOME").simplify_path()
	if not home.get_file().begins_with("kx-armor-check-") or not src.is_absolute_path():quit(2);return
	var dir=home.path_join("mutated-copies")
	DirAccess.make_dir_recursive_absolute(dir+"/ini/sdb_tsv")
	var original=Armor.new()
	if not original.load_local(src):printerr(original.error);quit(2);return
	for rec in original.sources:
		if DirAccess.copy_absolute(rec[0],dir.path_join("/".join(rec[4])))!=OK:quit(2);return
	var shop=Shop.new();ck(shop.load_local(dir).ok and shop.ids.size()==16,"source-only table copy")
	var profile={"gold":72,"level":13,"inventory":{}};var original_p=profile.duplicate(true);var quote=shop.quote(profile,"181000")
	ck(quote.ok,"valid quote")
	var other=profile.duplicate(true);ck(not shop.commit(other,quote.quote.token,func(_q):return {"ok":true}).ok and profile==original_p and other==original_p,"profile swap no purchase")
	quote=shop.quote(profile,"181000")
	var table=dir+"/ini/sdb_tsv/ItemType.tsv"
	var input=FileAccess.get_file_as_string(table);var lines=input.split("\n");var header=lines[0].strip_edges().trim_prefix("\uFEFF").split("\t")
	for i in range(1,lines.size()):
		if lines[i].begins_with("181000\t"):
			var row=lines[i].split("\t");row[header.find("ucRequiredSex")]="1";lines[i]="\t".join(row);break
	put(table,"\n".join(lines))
	ck(not shop.commit(profile,quote.quote.token,func(_q):return {"ok":true}).ok and profile==original_p,"changed local item table not purchased even if same byte count")
	ck(shop.load_local(dir).ok and shop.items["181000"].reason!="" and not shop.quote(profile,"181000").ok and shop.quote(profile,"180000").ok,"unhandled new restriction display-only, other verified rows still work")
	profile.inventory["181010"]=1
	ck(shop.armor.can_wear(profile,"181010").contains("17") and shop.armor.stats({"level":13,"inventory":{"181010":1},Armor.KEY:{"boots":"181010"}},100,50)==[100,50],"prepurchase allowed but tampered/ineligible row has no battle benefit")
	profile.inventory["181000"]=1;profile[Armor.KEY]={"boots":"181000"}
	ck(shop.armor.stats(profile,100,50)==[100,50],"display-only row never buffs")
	DirAccess.remove_absolute(dir+"/ini/EquipmentName.ini")
	ck(not shop.load_local(dir).ok and shop.items.is_empty() and shop.ids.is_empty() and not shop.quote(profile,"160000").ok and profile.gold==72,"missing slot map blocks trade and clears stale rows")
	print("ARMOR_GUARD ",JSON.stringify({"passed":pass_n,"failed":failed}));quit(0 if failed.is_empty() else 1)
