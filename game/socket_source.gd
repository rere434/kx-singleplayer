extends RefCounted
## Original 2001101 first-hole tool and 8001019 mana gem. No assumed second hole or generic weapon socket.
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const State=preload("res://game/addition_state.gd")
const FILES=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"]]
var root=""
var snapshots=[]
var quality=Quality.new()
var items={}
var materials={}
var error=""
func fail(s:String)->bool:
	error=s;snapshots=[];items={};materials={};return false
func current(deep:=false)->bool:
	if snapshots.size()!=FILES.size():return false
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var old=snapshots[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;snapshots=[];items={};materials={};error="";quality=Quality.new()
	if not path.is_absolute_path():return fail("没有展开的本机原资料。")
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432][i]:return fail("缺原表："+"/".join(FILES[i]))
		snapshots.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(snapshots[0].path).strip_edges()!="5670":return fail("仅核5670开孔与宝石。")
	var base=Gear.read_external(root)
	if not base.ok:return fail("原普通饰品类别或原属性不符。")
	var grades=quality.load_local(root,base.items)
	var raw=FileAccess.get_file_as_bytes(snapshots[2].path);var decoded=raw.get_string_from_utf8()
	if raw.has(0) or (decoded.to_utf8_buffer()!=raw and not (raw.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==raw.slice(3))):return fail("原物品表有损。")
	var lines=decoded.split("\n",false);if lines.is_empty():return fail("原物品表无列头。")
	var columns=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var h={}
	for k in columns:
		if h.has(k):return fail("原物表重复字段。")
		h[k]=h.size()
	for k in ["uID","szName","strDesc","strTypeDesc","uIDAction","ucGem1","ucGem2","uAmountLimit","unMonopoly","ucUseRule"]:
		if not h.has(k):return fail("缺必要原物字段。")
	for i in 5:
		if not h.has("unAttrPercentAdd_"+str(i)):return fail("缺宝石百分比列。")
	for i in 8:
		if not h.has("unAttrValueAdd_"+str(i)):return fail("缺宝石固定属性列。")
	var found={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r");var id=ln.get_slice("\t",h.uID)
		if id not in [State.DRILL,State.MANA_GEM]:continue
		var a=ln.split("\t")
		if found.has(id) or a.size()!=columns.size():return fail("开孔材料或宝石原记录重复/不完整。")
		var r={};for k in h:r[k]=a[h[k]]
		found[id]=r
	var drill=found.get(State.DRILL,{});var gem=found.get(State.MANA_GEM,{})
	if drill.get("szName")!="开天宝锥" or drill.get("uIDAction")!="8001470" or drill.get("unMonopoly")!="96" or drill.get("uAmountLimit")!="1" or not str(drill.get("strDesc","")).contains("除武器外的任何装备增加6000点灵气") or not str(drill.get("strDesc","")).contains("第一个洞"):return fail("开天宝锥原用途无明确首孔证据。")
	if gem.get("szName")!="初级法力宝石" or gem.get("ucGem1")!="255" or gem.get("ucGem2")!="0" or gem.get("uAmountLimit")!="1" or gem.get("ucUseRule")!="0" or gem.get("unMonopoly")!="0" or not str(gem.get("strDesc","")).contains("法力上限可以增加250点") or not str(gem.get("strDesc","")).contains("可以镶嵌到所有装备上"):return fail("初级法力宝石原用途无明确法力证据。")
	for i in 5:
		if gem["unAttrPercentAdd_"+str(i)]!="0":return fail("宝石有未知百分比。")
	for i in 8:
		if gem["unAttrValueAdd_"+str(i)]!=("250" if i==1 else "0"):return fail("宝石有未知固定属性。")
	materials={State.DRILL:{"name":drill.szName,"spirit":6000},State.MANA_GEM:{"name":gem.szName,"mp":int(gem.unAttrValueAdd_1)}}
	for id in Gear.IDS:
		var row=base.items[id]
		if row.get("ucGem1")!="0" or row.get("ucGem2")!="0":continue
		items[id]={"id":id,"name":row.szName,"level":int(row.usRequiredLevel),"uAmountLimit":row.uAmountLimit,"mp":int(gem.unAttrValueAdd_1)}
		if grades:
			for rank in range(1,5):
				var target=str(int(id)+rank);var q=quality.items.get(target,{})
				if q.get("ucGem1")=="0" and q.get("ucGem2")=="0":items[target]={"id":target,"name":q.szName,"level":int(q.usRequiredLevel),"uAmountLimit":q.uAmountLimit,"mp":int(gem.unAttrValueAdd_1)}
	if items.is_empty() or not current(true):return fail("没有已核零孔的可穿饰品。")
	return true
func has(id:String)->bool:return items.has(id) and (id in Gear.IDS or quality.current())
func transfer_issue(src:String,dest:String)->String:
	if not current(true) or not has(src) or not has(dest) or ((src not in Gear.IDS or dest not in Gear.IDS) and not quality.current(true)):return "原开孔/宝石谱无法核验，不消耗此标记件。"
	return ""
