extends SceneTree
const Sale=preload("res://game/ordinary_resale.gd")
const Jewelry=preload("res://game/jewelry_shop.gd")
const Armor=preload("res://game/armor_shop.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Book=preload("res://rules/rule_book.gd")
const Forge=preload("res://game/equipment_forge.gd")
var checks=0;var errors=[]
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:errors.append(what);printerr("RESALE_GUARD_FAIL ",what)
func write(path:String,s:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-resale-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var facts=Role.new();facts.load_local(external);var bk=Book.new();bk.setup();var growth=Growth.new().setup(bk)
	var p=facts.candidate(growth,1,0,"验售").profile;p.gold=100;p.inventory["110010"]=3;p.inventory["121010"]=2
	var source=ProjectSettings.globalize_path("user://source_fixture")
	for path in ["version.dat","ini/shop.dat","ini/EquipmentName.ini","ini/sdb_tsv/ItemType.tsv","ini/EquipImprove.dat"]:
		var dst=source.path_join(path);DirAccess.make_dir_recursive_absolute(dst.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(path),dst)==OK,"copy only ordinary source "+path)
	var shop=Jewelry.new();var rs=shop.load_local(source)
	if not rs.ok:printerr(rs);quit(3);return
	var sale=Sale.new();var r=sale.setup(source,shop)
	if not r.ok:printerr(r);quit(3);return
	ck(sale.allowed.size()==17 and sale.unit_price("110010")==29,"17 verified normal white items; not uRecoverWorth")
	var writer=func(_p):return {"ok":true}
	var orig=p.duplicate(true);var q=sale.quote(p,"110010",2)
	ck(q.ok and q.unit==29 and q.total==58 and p==orig,"quote amount2 detached no effect")
	ck(not sale.commit(p.duplicate(true),q.token,writer).ok and p==orig,"different role object cannot redeem same quote")
	p.inventory["110010"]=2
	ck(not sale.commit(p,q.token,writer).ok and p.gold==orig.gold,"inventory change invalidates original amount ticket")
	p=orig.duplicate(true)
	for n in [0,-1,0.5,4,10000]:
		ck(not sale.preview(p,"110010",n).ok,"reject illegal quantity "+str(n))
	ck(not sale.preview(p,"2002472",1).ok and not sale.preview(p,"8003000",1).ok and not sale.preview(p,"1000000",1).ok,"no quest/conversion item, forge stone, or other vendor meds")
	p.equipped="110010";ck(not sale.preview(p,"110010",1).ok,"raw equipment pointer blocks even if only stale/raw reference")
	p.equipped="";p.equipment_slots={"wrist":"121010"};ck(not sale.preview(p,"121010",1).ok,"raw accessory worn reference blocks")
	p.equipment_slots={};p.armor_worn_v1={"boots":"110010"};ck(not sale.preview(p,"110010",1).ok,"any existing raw worn reference protected conservatively")
	p.erase("armor_worn_v1");p.bound_items=["110010"];ck(not sale.preview(p,"110010",1).ok,"unknown binding schema fail closed")
	p.erase("bound_items");p.gold=Sale.CAP;ck(not sale.preview(p,"110010",1).ok,"no balance overflow")
	p.gold=100;p.inventory["110010"]=0.5;ck(not sale.preview(p,"110010",1).ok,"no fractional inventory")
	p.inventory["110010"]=3
	q=sale.quote(p,"110010",2)
	write(Sale.LOCAL,'{"return_percent":60}')
	ck(q.ok and not sale.commit(p,q.token,writer).ok and p.gold==100,"fee change before confirmation invalidates quote")
	write(Sale.LOCAL,'{"return_percent":50}')
	ck(sale.setup(source,shop).ok,"valid configuration reread")
	q=sale.quote(p,"110010",2);var actual=source.path_join("ini/shop.dat");var original=FileAccess.get_file_as_bytes(actual);var h=FileAccess.open(actual,FileAccess.READ_WRITE);h.seek_end();h.store_string("\n");h.close()
	ck(q.ok and not sale.commit(p,q.token,writer).ok and p.gold==100 and int(p.inventory["110010"])==3,"source changed between quote/confirm, no sale")
	h=FileAccess.open(actual,FileAccess.WRITE);h.store_buffer(original);h.close()
	# Owner-supported configuration can make one direct path very cheap; resale is capped by
	# actual preceding buy + local low-level forge fee rather than high target buy quote.
	write("user://jewelry_shop.local.json",'{"local_prices":{"121000":1,"121010":1000}}')
	write(Forge.LOCAL,'{"fee_overrides":{"121000":1,"181000":1}}')
	shop=Jewelry.new();rs=shop.load_local(source,{"local_prices":{"121000":1,"121010":1000}})
	if not rs.ok:printerr(rs);quit(3);return
	sale=Sale.new();r=sale.setup(source,shop)
	if not r.ok:printerr(r);quit(3);return
	ck(sale.forge_floor("121010")==2 and sale.unit_price("121010")==1,"buy1 + forge1 -> resale1, even target direct shop price1000")
	ck(sale.unit_price("121000")==0 and not sale.preview(p,"121000",1).ok,"buy rate1 must not resell for1 rounded upward")
	# Even a predecessor forbidden as resale can be purchased and used in an upgrade;
	# it MUST still be counted as a cheapest acquisition path.
	var ts=source.path_join("ini/sdb_tsv/ItemType.tsv");var rows=FileAccess.get_file_as_string(ts).split("\n")
	var header=rows[0].trim_prefix("\uFEFF").strip_edges().split("\t");var ix=header.find("uRecoverWorth")
	for i in range(1,rows.size()):
		if rows[i].begins_with("181000\t"):
			var cols=rows[i].split("\t");cols[ix]="1";rows[i]="\t".join(cols);break
	write(ts,"\n".join(rows))
	var armor=Armor.new();rs=armor.load_local(source)
	if not rs.ok:printerr(rs);quit(3);return
	sale=Sale.new();r=sale.setup(source,armor)
	if not r.ok:printerr(r);quit(3);return
	ck(not sale.allowed.has("181000") and sale.allowed.has("181010") and sale.forge_floor("181010")==32 and sale.unit_price("181010")==16,"resale-disallowed buyable lower armor still caps target after 1 silver forge")
	write(Sale.LOCAL,'{"return_percent":100}');ck(not sale.setup(source,armor).ok,"100% policy blocked; no equal-price loops")
	write(Sale.LOCAL,'{"return_percent":0}');ck(not sale.setup(source,armor).ok,"zero invalid percentage")
	write(Sale.LOCAL,'{"return_percent":50.5}');ck(not sale.setup(source,armor).ok,"nonintegral invalid percentage")
	write(Sale.LOCAL,'{"enabled":false}');ck(not sale.setup(source,armor).ok,"optional resale disabled without changing underlying buy")
	print("RESALE_GUARD ",JSON.stringify({"checks":checks,"errors":errors}));quit(0 if errors.is_empty() else 1)
