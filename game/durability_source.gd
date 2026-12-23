extends RefCounted
## Native raw cap retained. A historical exact grade-3 rough staff displays 95 and source row is 950.
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const State=preload("res://game/addition_state.gd")
const FILES=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"]]
var root=""
var files=[]
var items={}
var quality=Quality.new()
var ore={}
var error=""
func fail(why:String)->bool:
	error=why;files=[];items={};ore={};return false
func current(deep:=false)->bool:
	if files.size()!=FILES.size():return false
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var old=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];items={};ore={};error="";quality=Quality.new()
	if not path.is_absolute_path():return fail("缺本机展开原表。")
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432][i]:return fail("缺原表："+"/".join(FILES[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(files[0].path).strip_edges()!="5670":return fail("仅已核5670物品量纲。")
	var base=Gear.read_external(root)
	if not base.ok:return fail("饰品类别或基础属性未核。")
	var grades=quality.load_local(root,base.items)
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
	if items.is_empty() or not current(true):return fail("无可靠耐久饰品谱。")
	return true
func has(id:String)->bool:
	return items.has(id) and (id in Gear.IDS or quality.current())
func transfer_issue(src:String,dest:String,lost:int)->String:
	if not current(true) or not has(src) or not has(dest) or ((src not in Gear.IDS or dest not in Gear.IDS) and not quality.current(true)):return "原耐久字段缺证，不能迁移该标记个体。"
	if lost>=int(items[src].max) or lost>=int(items[dest].max):return "耐久已耗尽，不能借升级/品改恢复；先特修。"
	return ""
