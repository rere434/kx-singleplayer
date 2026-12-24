extends RefCounted
## Match the 7 native gem families to the original table, descriptions and official restrictions.
## Only attached accessory and independent belt consumers with verified runtime effects can purchase/inlay.
const GROUPS=[
	{"kind":"power","title":"战斗力","values":[2,4,5],"mask":"255","attr":0,"phrase":"额外战斗力可增加%d点","where":"所有装备"},
	{"kind":"damage","title":"加伤害","values":[250,400,500],"mask":"1","attr":0,"phrase":"给对方造成的伤害可以增加%d点","where":"武器"},
	{"kind":"reduction","title":"减伤害","values":[2,4,5],"mask":"136","attr":-1,"phrase":"受到的伤害减少%d%%","where":"配饰，耳坠"},
	{"kind":"experience","title":"经验","values":[5,8,10],"mask":"255","attr":-1,"phrase":"多获得%d％的升级经验","where":"所有装备"},
	{"kind":"life","title":"生命","values":[500,800,1000],"mask":"18","attr":0,"phrase":"生命上限可以增加%d点","where":"衣服，腰带"},
	{"kind":"speed","title":"敏捷","values":[50,80,100],"mask":"255","attr":7,"phrase":"敏捷可以增加%d点","where":"所有装备"},
	{"kind":"mana","title":"法力","values":[250,400,500],"mask":"255","attr":1,"phrase":"法力上限可以增加%d点","where":"所有装备"}
]
const DB=preload("res://runtime/content_db.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const Weapon=preload("res://game/weapon_socket_source.gd")
const State=preload("res://game/addition_state.gd")
const FILES=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"]]
var root=""
var snapshots=[]
var power_terms=preload("res://game/equipment_power_terms.gd").new()
var quality=Quality.new()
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
var materials={}
var gem_catalog={}
var error=""
func fail(s:String)->bool:
	error=s;snapshots=[];items={};advanced_accessory_items={};converted_items={};belt_items={};boots_items={};robe_items={};armor_graded_items={};weapon_items={};weapon_graded_items={};weapon_advanced_items={};materials={};gem_catalog={};return false
func current(deep:=false)->bool:
	if snapshots.size()!=FILES.size():return false
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var old=snapshots[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or p!=old.path or f.get_length()!=old.size or FileAccess.get_modified_time(p)!=old.mtime or (deep and FileAccess.get_sha256(p)!=old.sha):return false
	return true
func load_local(path:String)->bool:
	nimbus_source=null
	root=path;snapshots=[];items={};advanced_accessory_items={};converted_items={};belt_items={};boots_items={};robe_items={};armor_graded_items={};weapon_items={};weapon_graded_items={};weapon_advanced_items={};materials={};gem_catalog={};error="";quality=Quality.new();belt_source=Armor.new();robe_source=Robe.new();weapon_source=Weapon.new()
	if not path.is_absolute_path():return fail("没有展开的本机原资料。")
	var db=DB.new();db.root_path=root
	for i in FILES.size():
		var p=db._safe_file(FILES[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>[128,2097152,33554432][i]:return fail("缺原表："+"/".join(FILES[i]))
		snapshots.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(snapshots[0].path).strip_edges()!="5670":return fail("仅核5670开孔与宝石。")
	var base=Gear.read_external(root)
	if not base.ok:return fail("原普通饰品类别或原属性不符。")
	var grades=quality.load_local(root,base.items,true,false)
	var raw_belts={};var raw_boots={};var raw_robes={};var raw_weapons={}
	if weapon_source.load_local(root):raw_weapons=weapon_source.rows
	if belt_source.load_local(root):
		for id in belt_source.ids:
			var r=belt_source.rows[id]
			if r.reason=="" and r.get("ucGem1")=="0" and r.get("ucGem2")=="0" and State.wear_cap(r)>0:
				if r.slot=="belt":raw_belts[id]=r
				elif r.slot=="boots":raw_boots[id]=r
	if robe_source.load_local(root):
		for id in robe_source.ids:
			var r=robe_source.rows[id]
			if r.reason=="" and r.get("ucGem1")=="0" and r.get("ucGem2")=="0" and State.wear_cap(r)>0:raw_robes[id]=r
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
		if id not in [State.DRILL,State.DRILL2,State.BLOOD,State.BLOOD3,State.BLOOD10] and not State.gem_id(id):continue
		var a=ln.split("\t")
		if found.has(id) or a.size()!=columns.size():return fail("开孔材料或宝石原记录重复/不完整。")
		var r={};for k in h:r[k]=a[h[k]]
		found[id]=r
	var drills=[{"id":State.DRILL,"name":"开天宝锥","action":"8001470","spirit":6000,"hole":"第一个洞"},{"id":State.DRILL2,"name":"辟地宝钻","action":"8001471","spirit":18000,"hole":"第二个洞"}]
	for proof in drills:
		var row=found.get(proof.id,{})
		if row.get("szName")!=proof.name or row.get("uIDAction")!=proof.action or row.get("unMonopoly")!="96" or row.get("uAmountLimit")!="1" or not str(row.get("strDesc","")).contains("除武器外的任何装备增加%d点灵气"%proof.spirit) or not str(row.get("strDesc","")).contains(proof.hole):continue
		materials[proof.id]={"name":proof.name,"spirit":proof.spirit}
	if not materials.has(State.DRILL):return fail("开天宝锥原用途无明确首孔证据。")
	var blood=found.get(State.BLOOD,{})
	if blood.get("szName")=="血脂石" and blood.get("strTypeDesc")=="宝石" and blood.get("uIDAction")=="0" and blood.get("unMonopoly")=="0" and blood.get("uAmountLimit")=="1" and str(blood.get("strDesc","")).contains("提升装备品质"):
		materials[State.BLOOD]={"name":blood.szName,"quality_forge":str(blood.strDesc).contains("一定几率使装备品质提升")}
		for pack in [[State.BLOOD3,"三宝血脂石礼包","96","内含3颗",3],[State.BLOOD10,"至尊血脂石包","64","内装10个",10]]:
			var r=found.get(pack[0],{})
			if r.get("szName")==pack[1] and r.get("unMonopoly")==pack[2] and r.get("uIDAction")=="9200000" and r.get("uAmountLimit")=="1" and str(r.get("strDesc","")).contains(pack[3]+"血脂石"):
				materials[pack[0]]={"name":pack[1],"quantity":pack[4]}
	for id in State.gem_ids():
		var r=found.get(id,{});var offset=int(id)-8001001;var group=GROUPS[offset/3];var rank=offset%3;var amount=group.values[rank]
		if r.get("szName")!=State.gem_name(id) or r.get("ucGem1")!=group.mask or r.get("ucGem2")!="0" or r.get("uAmountLimit")!="1" or r.get("ucUseRule")!="0" or r.get("unMonopoly")!="0" or r.get("uIDAction")!="0":continue
		var desc=str(r.get("strDesc",""))
		if not desc.contains(group.phrase%amount) or not desc.contains(group.where):continue
		var valid=true
		for i in 5:
			if r["unAttrPercentAdd_"+str(i)]!="0":valid=false
		for i in 8:
			if r["unAttrValueAdd_"+str(i)]!=(str(amount) if i==int(group.attr) else "0"):valid=false
		if not valid:continue
		var spec={"id":id,"name":r.szName,"kind":group.kind,"rank":rank+1,"value":amount,"where":group.where,"live":group.kind in ["mana","speed","reduction","experience","power"] or (group.kind=="life" and (not raw_belts.is_empty() or not raw_robes.is_empty())) or (group.kind=="damage" and not raw_weapons.is_empty() and materials.has(State.BLOOD) and materials.has(State.BLOOD3) and materials.has(State.BLOOD10)),"mp":amount if group.kind=="mana" else 0,"source_numeric":group.attr>=0}
		gem_catalog[id]=spec
		if spec.live:materials[id]=spec
	if not materials.has(State.MANA_GEM):return fail("初级法力宝石原用途无明确法力证据。")
	for id in Gear.IDS:
		var row=base.items[id]
		if row.get("ucGem1")!="0" or row.get("ucGem2")!="0":continue
		items[id]=equipment(id,row)
		if grades:
			for rank in range(1,5):
				var target=str(int(id)+rank);var q=quality.items.get(target,{})
				if q.get("ucGem1")=="0" and q.get("ucGem2")=="0":items[target]=equipment(target,q)
	if grades:
		for id in quality.converted.keys()+quality.shop_alternates.keys():
			var r=quality.accessory_row(id)
			if r.get("ucGem1")=="0" and r.get("ucGem2")=="0":converted_items[id]=equipment(id,r)
		for id in quality.advanced_items:
			var row=quality.advanced_items[id]
			if row.get("ucGem1")=="0" and row.get("ucGem2")=="0":advanced_accessory_items[id]=equipment(id,row)
	for id in raw_belts:belt_items[id]=equipment(id,raw_belts[id],true)
	for id in raw_boots:boots_items[id]=equipment(id,raw_boots[id],false,false,"boots")
	for id in raw_robes:robe_items[id]=equipment(id,raw_robes[id],false,false,"robe")
	if grades and quality.armor_grade.current():
		belt_source.attach_grades(quality.armor_grade);robe_source.attach_grades(quality.armor_grade)
		var all_armor=quality.armor_grade.all_items()
		for id in all_armor:
			var r=all_armor[id]
			if (int(r.quality_rank)>0 or r.get("advanced",false)) and (belt_source.row_current(id) or robe_source.row_current(id)):
				var proof=equipment(id,r,r.slot=="belt",false,r.slot)
				proof.name=r.name+"〔品质%d〕"%int(r.quality_rank);armor_graded_items[id]=proof
	if not raw_weapons.is_empty() and materials.has(State.BLOOD) and materials.has(State.BLOOD3) and materials.has(State.BLOOD10):
		for id in raw_weapons:weapon_items[id]=equipment(id,raw_weapons[id],false,true)
		for id in weapon_source.grade_rows:
			var w=weapon_source.grade_rows[id];var proof=equipment(id,w,false,true);proof.name=w.name+"〔品质%d〕"%int(w.quality_rank);weapon_graded_items[id]=proof
		for id in weapon_source.advanced_rows:
			var w=weapon_source.advanced_rows[id];var proof=equipment(id,w,false,true);proof.name=w.name+"〔品质%d〕"%int(w.quality_rank);weapon_advanced_items[id]=proof
	else:
		for id in [State.BLOOD,State.BLOOD3,State.BLOOD10]:materials.erase(id)
	if items.is_empty() or not current(true):return fail("没有已核零孔的可穿装备。")
	return true
func equipment(id:String,row:Dictionary,belt:=false,weapon:=false,armor_slot: String="")->Dictionary:
	var live={}
	for gem in gem_catalog:
		var spec=gem_catalog[gem]
		if not spec.live:continue
		if spec.kind=="life" and not belt and armor_slot!="robe":continue
		if spec.kind=="damage" and not weapon:continue
		if spec.kind=="reduction" and (belt or weapon or armor_slot!="" or Gear.slot_for(id) not in ["charm","ear"]):continue
		live[gem]=spec.duplicate(true)
	return {"id":id,"name":row.get("name","") if (belt or weapon or armor_slot!="") else row.szName,"level":int(row.level if weapon else row.usRequiredLevel),"uAmountLimit":row.uAmountLimit,"mp":250,"gems":live,"belt":belt,"weapon":weapon,"armor_slot":"belt" if belt else armor_slot}
func all_accessory_items()->Dictionary:
	var out=items.duplicate();out.merge(advanced_accessory_items);out.merge(converted_items);return out
func row(id:String)->Dictionary:return converted_items.get(id,items.get(id,advanced_accessory_items.get(id,belt_items.get(id,boots_items.get(id,robe_items.get(id,weapon_items.get(id,weapon_graded_items.get(id,weapon_advanced_items.get(id,armor_graded_items.get(id,{}))))))))))
func item_current(id:String,deep:=false)->bool:
	if advanced_accessory_items.has(id) or converted_items.has(id):return quality.entry_current(id,deep)
	if armor_graded_items.has(id):
		return quality.armor_grade.current(deep) and (robe_source.row_current(id,deep) if robe_source.rows.has(id) else belt_source.row_current(id,deep))
	if belt_items.has(id) or boots_items.has(id):return belt_source.current(deep)
	if robe_items.has(id):return robe_source.current(deep)
	if weapon_id(id):return weapon_source.item_current(id,deep)
	return items.has(id) and (id in Gear.IDS or quality.current(deep))
func material_current(id:String,deep:=false)->bool:
	if not materials.has(id):return false
	var kind=materials[id].get("kind","")
	if kind=="life":return (not belt_items.is_empty() and belt_source.current(deep)) or (not robe_items.is_empty() and robe_source.current(deep))
	if kind=="damage" or id in [State.BLOOD,State.BLOOD3,State.BLOOD10]:return not weapon_items.is_empty() and weapon_source.current(deep)
	return true
## Original official gem fusion: exact same type and adjacent quality. Material availability
## still means an implemented, verified consumer, not mere existence of a catalog row.
func fusion_recipe(id:String,deep:=false)->Dictionary:
	if not current(deep) or not State.gem_id(id) or not material_current(id,deep):return {}
	var low=gem_catalog.get(id,{})
	if not low.get("live",false) or int(low.get("rank",0)) not in [1,2]:return {}
	var dest=str(int(id)+1);var high=gem_catalog.get(dest,{})
	if not high.get("live",false) or high.get("kind")!=low.kind or int(high.get("rank",0))!=int(low.rank)+1 or not material_current(dest,deep):return {}
	return {"input":id,"output":dest,"rank":int(low.rank),"quantity":10 if int(low.rank)==1 else 30,"kind":low.kind}
func compatible(id:String,gem:String)->bool:return has(id) and row(id).gems.has(gem)
var nimbus_source
func nimbus_current(deep:=false)->bool:
	if nimbus_source==null or nimbus_source.root!=root:
		nimbus_source=preload("res://game/equipment_nimbus_source.gd").new()
		if not nimbus_source.load_local(root):return false
	return nimbus_source.current(deep)
func piece_ok(id:String,piece:Dictionary)->bool:
	if not has(id):return false
	if not piece.has("socket"):return true
	var weapon=weapon_id(id)
	if weapon!=(piece.socket.get("method","")=="weapon_blood"):return false
	if weapon:
		if not material_current(State.BLOOD):return false
	elif int(piece.socket.holes)==2 and not materials.has(State.DRILL2) and (int(piece.get("nimbus",{}).get("opened_mask",0))&2)==0:return false
	if piece.has("nimbus") and not nimbus_current(true):return false
	for gem in State.socket_gems(piece):
		if not compatible(id,gem):return false
	return true
func weapon_id(id:String)->bool:return weapon_items.has(id) or weapon_graded_items.has(id) or weapon_advanced_items.has(id)
func has(id:String)->bool:return item_current(id)
func role_issue(p:Dictionary,id:String)->String:
	return robe_source.role_issue(p,id) if robe_source.rows.has(id) else ""
func transfer_issue(src:String,dest:String,piece:Dictionary={})->String:
	if not current(true) or not item_current(src,true) or not item_current(dest,true):return "原开孔/宝石谱无法核验，不消耗此标记件。"
	if not piece_ok(src,piece) or not piece_ok(dest,piece):return "原孔数或每孔宝石与目标部位不符，不消耗此标记件。"
	return ""
