extends RefCounted
## Native raw cap retained. A historical exact grade-3 rough staff displays 95 and source row is 950.
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const Weapon=preload("res://game/weapon_socket_source.gd")
const State=preload("res://game/addition_state.gd")
const FILES=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"]]
var root=""
var files=[]
var items={}
var advanced_accessory_items={}
var converted_items={}
var belt_items={}
var boots_items={}
var robe_items={}
var armor_graded_items={}
var belt_source=Armor.new()
var robe_source=Robe.new()
var weapon_source=Weapon.new()
var weapon_items={}
var weapon_graded_items={}
var weapon_advanced_items={}
var quality=Quality.new()
var special_terms=preload("res://game/special_repair_terms.gd").new()
var ore={}
var error=""
func fail(why:String)->bool:
	error=why;files=[];items={};advanced_accessory_items={};converted_items={};belt_items={};boots_items={};robe_items={};armor_graded_items={};weapon_items={};weapon_graded_items={};weapon_advanced_items={};ore={};return false
func current(deep:=false)->bool:
	if files.size()!=FILES.size():return false
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	special_terms=preload("res://game/special_repair_terms.gd").new()
	root=path;files=[];items={};advanced_accessory_items={};converted_items={};belt_items={};boots_items={};robe_items={};armor_graded_items={};weapon_items={};weapon_graded_items={};weapon_advanced_items={};ore={};error="";quality=Quality.new();belt_source=Armor.new();robe_source=Robe.new();weapon_source=Weapon.new()
	if not path.is_absolute_path():return fail("缺本机展开原表。")
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432][i]:return fail("缺原表："+"/".join(FILES[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(files[0].path).strip_edges()!="5670":return fail("仅已核5670物品量纲。")
	var base=Gear.read_external(root)
	if not base.ok:return fail("饰品类别或基础属性未核。")
	var grades=quality.load_local(root,base.items,true,false)
	var raw=FileAccess.get_file_as_bytes(files[2].path);var decoded=raw.get_string_from_utf8()
	if raw.has(0) or (decoded.to_utf8_buffer()!=raw and not (raw.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==raw.slice(3))):return fail("物品表有损。")
	var lines=decoded.split("\n",false);if lines.is_empty():return fail("物品表无列头。")
	var h={};var columns=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t")
	for k in columns:
		if h.has(k):return fail("重复物品字段。")
		h[k]=h.size()
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit","ucUseRule","unMonopoly","uIDAction"]:
		if not h.has(k):return fail("缺矿石原字段。")
	var found={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r");var id=line.get_slice("\t",h.uID)
		if id!=State.GOLD_ORE:continue
		var values=line.split("\t")
		if not found.is_empty() or values.size()!=columns.size():return fail("品质10金矿记录重复/残缺。")
		for k in h:found[k]=values[h[k]]
	if found.get("szName")!="品质10的金矿" or found.get("strTypeDesc")!="矿石" or found.get("strDesc")!="品质优秀的金矿石" or found.get("uAmountLimit")!="1" or found.get("ucUseRule")!="0" or found.get("unMonopoly")!="0" or found.get("uIDAction")!="0":return fail("缺真正品质10金矿；不借另一类矿。")
	ore={"id":State.GOLD_ORE,"name":found.szName}
	for id in Gear.IDS:
		var b=base.items[id];var m=State.wear_cap(b)
		if m<1:continue
		items[id]={"name":b.szName,"level":int(b.usRequiredLevel),"uAmountLimit":b.uAmountLimit,"max":m}
		if grades:
			for rank in range(1,5):
				var n=str(int(id)+rank);var row=quality.items.get(n,{})
				var cap=State.wear_cap(row)
				if cap>0:items[n]={"name":row.szName,"level":int(row.usRequiredLevel),"uAmountLimit":row.uAmountLimit,"max":cap}
	if grades:
		for id in quality.converted.keys()+quality.shop_alternates.keys():
			var r=quality.accessory_row(id);var cap=State.wear_cap(r)
			if cap>0:converted_items[id]={"name":r.szName,"level":int(r.usRequiredLevel),"uAmountLimit":r.uAmountLimit,"max":cap}
		for id in quality.advanced_items:
			var row=quality.advanced_items[id];var cap=State.wear_cap(row)
			if cap>0:advanced_accessory_items[id]={"name":row.szName,"level":int(row.usRequiredLevel),"uAmountLimit":row.uAmountLimit,"max":cap}
	if belt_source.load_local(root):
		for id in belt_source.ids:
			var belt=belt_source.rows[id];var cap=State.wear_cap(belt)
			if belt.reason=="" and belt.get("ucGem1")=="0" and belt.get("ucGem2")=="0" and cap>0:
				var dest=belt_items if belt.slot=="belt" else boots_items
				dest[id]={"name":belt.name,"level":int(belt.usRequiredLevel),"uAmountLimit":belt.uAmountLimit,"max":cap}
	if robe_source.load_local(root):
		for id in robe_source.ids:
			var robe=robe_source.rows[id];var cap=State.wear_cap(robe)
			if robe.reason=="" and robe.get("ucGem1")=="0" and robe.get("ucGem2")=="0" and cap>0:
				robe_items[id]={"name":robe.name,"level":int(robe.usRequiredLevel),"uAmountLimit":robe.uAmountLimit,"max":cap}
	if grades and quality.armor_grade.current():
		belt_source.attach_grades(quality.armor_grade);robe_source.attach_grades(quality.armor_grade)
		var all_armor=quality.armor_grade.all_items()
		for id in all_armor:
			var r=all_armor[id];var cap=State.wear_cap(r)
			if (int(r.quality_rank)>0 or r.get("advanced",false)) and cap>0 and (belt_source.row_current(id) or robe_source.row_current(id)):
				armor_graded_items[id]={"name":r.name+"〔品质%d〕"%int(r.quality_rank),"level":int(r.usRequiredLevel),"uAmountLimit":r.uAmountLimit,"max":cap}
	if weapon_source.load_local(root):
		for id in weapon_source.rows:
			var r=weapon_source.rows[id];weapon_items[id]={"name":r.name,"level":r.level,"uAmountLimit":r.uAmountLimit,"max":State.wear_cap(r)}
		for id in weapon_source.grade_rows:
			var r=weapon_source.grade_rows[id];weapon_graded_items[id]={"name":r.name+"〔品质%d〕"%int(r.quality_rank),"level":r.level,"uAmountLimit":r.uAmountLimit,"max":State.wear_cap(r)}
		for id in weapon_source.advanced_rows:
			var r=weapon_source.advanced_rows[id];weapon_advanced_items[id]={"name":r.name+"〔品质%d〕"%int(r.quality_rank),"level":r.level,"uAmountLimit":r.uAmountLimit,"max":State.wear_cap(r)}
	if items.is_empty() or not current(true):return fail("无可靠耐久装备谱。")
	return true
func row(id:String)->Dictionary:return converted_items.get(id,items.get(id,advanced_accessory_items.get(id,belt_items.get(id,boots_items.get(id,robe_items.get(id,weapon_items.get(id,weapon_graded_items.get(id,weapon_advanced_items.get(id,armor_graded_items.get(id,{}))))))))))
func item_current(id:String,deep:=false)->bool:
	if advanced_accessory_items.has(id) or converted_items.has(id):return quality.entry_current(id,deep)
	if armor_graded_items.has(id):
		return quality.armor_grade.current(deep) and (robe_source.row_current(id,deep) if robe_source.rows.has(id) else belt_source.row_current(id,deep))
	if belt_items.has(id) or boots_items.has(id):return belt_source.current(deep)
	if robe_items.has(id):return robe_source.current(deep)
	if weapon_id(id):return weapon_source.item_current(id,deep)
	return items.has(id) and (id in Gear.IDS or quality.current(deep))
func weapon_id(id:String)->bool:return weapon_items.has(id) or weapon_graded_items.has(id) or weapon_advanced_items.has(id)
func has(id:String)->bool:return item_current(id)
func role_issue(p:Dictionary,id:String)->String:
	return robe_source.role_issue(p,id) if robe_source.rows.has(id) else ""
func special_grade(id:String,deep:=false)->Dictionary:
	if not item_current(id,deep) or not special_terms.checked(root,deep):return {}
	# Do not derive native quality from the item's last digit or the physical '+N' mark.
	var r={}
	if weapon_id(id):
		var g=weapon_source.grade_source
		if g.has(id) and g.current(deep):r=g.row(id)
	elif quality.entry_current(id,deep):r=quality.entry(id)
	if not State.number(r.get("quality_rank"),0,4):return {}
	return {"grade":int(r.quality_rank),"terms_sha":special_terms.snapshot.sha}
func transfer_issue(src:String,dest:String,lost:int)->String:
	if not current(true) or not item_current(src,true) or not item_current(dest,true):return "原耐久字段缺证，不能迁移该标记个体。"
	if lost>=int(row(src).max) or lost>=int(row(dest).max):return "耐久已耗尽，不能借升级/品改恢复；先特修。"
	return ""
