extends SceneTree
## Real registry read-only. Mutations confined to two private copies under a new disposable HOME.
const Shop=preload("res://game/grocery_shop.gd")
const Med=preload("res://game/grocery_medicine.gd")
var ok=true
var count=0
func check(v:bool,s:String):
	count+=1
	if not v:ok=false;printerr("GROCERY_GUARD_FAIL ",s)
func _initialize():
	var arg=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):arg=a.trim_prefix("--asset-root=")
	var home=OS.get_environment("KX_MEDICINE_UI_HOME")
	var tmp=ProjectSettings.globalize_path("user://goods-variant")
	if not home.get_file().begins_with("kx-grocery-ui-") or not tmp.begins_with(home+"/") or DirAccess.dir_exists_absolute(tmp) or arg=="":quit(2);return
	DirAccess.make_dir_recursive_absolute(tmp.path_join("ini/sdb_tsv"))
	for rel in ["ini/shop.dat","ini/sdb_tsv/ItemType.tsv"]:
		check(DirAccess.copy_absolute(arg.path_join(rel),tmp.path_join(rel))==OK,"copy only two plaintext fixtures")
	var shop=Shop.new();var med=Med.new()
	check(shop.load_local(tmp).ok and med.load_source(tmp),"independent verified six medicines")
	check(med.items.size()==6 and med.config.is_empty(),"six items but never gifted")
	var p={"inventory":{},"gold":200,"level":1,"wins":1,"claimed":["win"]}
	check(not med.eligible(p) and not med.claim(p,tmp,true,func(_p):return {"ok":true}).ok,"never issued as a bundle")
	check(not med.available(tmp,false) and not med.available(arg,true),"ordinary current root only")
	var other=p.duplicate(true)
	var q=shop.quote(p,"1001000")
	check(q.ok and not shop.commit(other,int(q.quote.token),func(_p):return {"ok":true}).ok and other.gold==200,"old quote invalid if same values different profile")
	q=shop.quote(p,"1001000");p.gold-=1
	check(not shop.commit(p,q.quote.token,func(_p):return {"ok":true}).ok and p.inventory.is_empty(),"balance changed since quote")
	p.inventory["1001000"]=5;check(shop.quote(p,"1001000").code=="stack","single-stack limit and no overflow");p.inventory.clear()
	check(not shop.load_local(tmp,{"local_price_percent":0}).ok,"reject zero local price")
	check(not shop.load_local(tmp,{"local_prices":{"2010014":1}}).ok,"no unsupported item overrides")
	check(not shop.load_local(tmp,{"currency":"diamonds"}).ok,"no alternate currency")
	check(shop.load_local(tmp,{"local_price_percent":10,"local_prices":{"1001000":2}}).ok and shop.price("1001000")==2 and shop.price("1000000")==180,"configurable verified price")
	check(shop.load_local(tmp).ok and shop.price("1001000")==9,"default local prices restored")
	q=shop.quote(p,"1001000")
	var t=tmp.path_join("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(t,FileAccess.READ);var lines=PackedStringArray();var h=f.get_line();lines.append(h)
	var idx=h.split("\t").find("unAttrValueAdd_1")
	while not f.eof_reached():
		var s=f.get_line()
		if s.begins_with("1001000\t"):
			var a=s.split("\t");a[idx]="200";s="\t".join(a)
		lines.append(s)
	f.close();f=FileAccess.open(t,FileAccess.WRITE);f.store_string("\n".join(lines));f.close()
	check(not shop.commit(p,q.quote.token,func(_p):return {"ok":true}).ok and p.inventory.is_empty(),"do not commit after source changed")
	check(not med.catalog.current(tmp,true),"stale source checksum detected")
	check(shop.load_local(tmp).ok and shop.quote(p,"1001000").code=="display_only" and shop.quote(p,"1001010").ok,"200-MP mismatch blocks only the affected source item")
	check(med.load_source(tmp) and not med.items.has("1001000") and med.items.size()==5,"variant not silently replaced by updated or legacy potion")
	DirAccess.remove_absolute(tmp.path_join("ini/shop.dat"))
	check(not shop.load_local(tmp).ok and not med.load_source(tmp),"removed required table; refuses buy and use")
	print("GROCERY_GUARD ",JSON.stringify({"checks":count,"passed":ok}));quit(0 if ok else 1)
