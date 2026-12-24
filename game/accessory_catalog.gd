extends RefCounted
## Verified subset of ordinary jewelry. Never infer that other gear in ItemType.tsv is playable.
const Db=preload("res://runtime/content_db.gd")
const Addition=preload("res://game/addition_state.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const IDS=["111010","111020","111030","110010","110020","110030","120000","120010","120020","120030","121000","121010","121020","121030","140030","150020","150030"]
const TYPES={"110":"法力型玉佩类","111":"生命型玉佩类","120":"生命型手镯类","121":"攻击型手镯类","140":"攻击型戒指类","150":"生命型耳环类"}
const SLOTS={"charm":"佩符","wrist":"护腕","ring":"戒指","ear":"耳坠"}
const TYPESLOT={"110":"charm","111":"charm","120":"wrist","121":"wrist","140":"ring","150":"ear"}
const SIG="f5d7d68682c86f549fc6b9f32786f0c747da997a94b85a3aeeee266575f545c0"
const ALT=["uEmoneyPrice","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]
static func fail(msg:String)->Dictionary:return {"ok":false,"count":0,"message":msg,"items":{}}
static func read_external(root:String)->Dictionary:
	if root.is_empty() or not root.is_absolute_path():return fail("没有外部原表目录。")
	var db=Db.new();db.root_path=root
	var path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"]);var types=db._safe_file(["ini","EquipmentName.ini"])
	if path=="" or types=="":return fail("缺少物品表或装备分类表。")
	var ty=FileAccess.open(types,FileAccess.READ)
	if not ty or ty.get_length()>2097152:return fail("装备分类表不能读取。")
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not cp is String:return fail("缺少装备分类中文映射。")
	db._cp=cp;var verified={}
	for l in db._decode(ty.get_buffer(ty.get_length()),false).split("\n"):
		var t=l.strip_edges().split(",",true)
		if t.size()!=2 or not TYPES.has(t[0]):continue
		if t[1]!=TYPES[t[0]] or verified.has(t[0]):return fail("装备类别与已核实资料不同。")
		verified[t[0]]=true
	if verified.size()!=TYPES.size():return fail("缺少已核类别，不能推测佩戴部位。")
	var fd=FileAccess.open(path,FileAccess.READ)
	if not fd or fd.get_length()>33554432:return fail("物品表不可读或超限。")
	var size=fd.get_length();var bytes=fd.get_buffer(size)
	if bytes.size()!=size or bytes.has(0):return fail("物品表有损或包含空字节。")
	var decoded=bytes.get_string_from_utf8()
	var raw=decoded.to_utf8_buffer()
	if raw!=bytes and not (bytes.slice(0,3)==PackedByteArray([239,187,191]) and raw==bytes.slice(3)):return fail("物品表 UTF-8 有损。")
	var lines=decoded.split("\n",true)
	if lines.is_empty():return fail("物品表没有列头。")
	var header=lines[0].trim_suffix("\r").trim_prefix("\uFEFF").split("\t",true);var cols={}
	for i in header.size():
		if cols.has(header[i]):return fail("物品表列重复。")
		cols[header[i]]=i
	if not cols.has("uID") or not cols.has("szName"):return fail("物品表缺ID或名称。")
	var keys=Array(header);keys.erase("strDesc");keys.erase("strTypeDesc");keys.sort()
	var names: Array=[];var records={};var signatures={}
	for index in range(1,lines.size()):
		var line=lines[index].trim_suffix("\r")
		var id=line.get_slice("\t",cols.uID)
		if not id in IDS:continue
		var r=line.split("\t",true)
		if r.size()!=cols.size() or records.has(id):return fail("原料有损或出现重号。")
		var vals=PackedStringArray()
		var packed={"slot":TYPESLOT[id.left(3)]}
		for k in keys:
			var v=r[cols[k]]
			vals.append(k+"="+v);packed[k]=v
		signatures[id]="\t".join(vals);records[id]=packed
	if records.size()!=IDS.size():return fail("未集齐17行核过的装备。")
	for id in IDS:names.append(signatures[id])
	# Fingerprint of ordinary, known table fields only. This is a version identity guard, not an anti-cheat system.
	if "\n".join(names).sha256_text()!=SIG:return fail("17件的基础字段与已核版不符，不开放这批外部装备或价格。")
	return {"ok":true,"count":records.size(),"items":records,"message":"饰品核实17件，同类替换。"}
static func slot_for(id:String)->String:
	# These bounds mirror reachable grade-four counterparts only. Ownership,
	# original reversible edge and table proof are still required by the book.
	if id.length()==6 and id.is_valid_int() and str(int(id))==id and id.right(1)=="4":
		if id.left(3)=="141" and int(id.right(3))>=34 and int(id.right(3))<=Scope.MAX_PRIMARY_ACCESSORY_SUFFIX:return "ring"
		if id.left(3)=="151" and int(id.right(3))>=24 and int(id.right(3))<=Scope.MAX_PRIMARY_ACCESSORY_SUFFIX:return "ear"
	if id=="141033":return "ring"
	if id=="151023":return "ear"
	if id in IDS:return str(TYPESLOT.get(id.left(3),""))
	# A non-base ID is only wearable/stats-bearing if its actual table row is in the loaded catalog.
	if id.length()==6 and id.right(1) in ["1","2","3","4"] and id.left(5)+"0" in IDS:return str(TYPESLOT.get(id.left(3),""))
	# High family slot classification alone does not confer ownership or actual
	# playability: all equip/stat/consumption gates require loaded grade proof.
	if id.length()==6 and id.is_valid_int() and str(int(id))==id and TYPESLOT.has(id.left(3)) and int(id.right(3))>=40 and int(id.right(3))<=Scope.MAX_PRIMARY_ACCESSORY_SUFFIX and int(id.right(1))<=4:return str(TYPESLOT[id.left(3)])
	return ""
static func owned(p:Dictionary,id:String)->bool:
	if not p.get("inventory") is Dictionary:return false
	var n=p.inventory.get(id,0)
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and n==floor(n) and n>0 and n<=999999
static func worn(p:Dictionary,slot:String)->String:
	if slot not in SLOTS:return ""
	var aux:Variant=p.get("equipment_slots",{})
	var id:Variant=p.get("equipped","") if slot=="charm" else (aux.get(slot,"") if aux is Dictionary else "")
	return str(id) if id is String and slot_for(str(id))==slot else ""
static func change(p:Dictionary,slot:String,id:String)->bool:
	if not SLOTS.has(slot) or (id!="" and slot_for(id)!=slot):return false
	if slot=="charm":p.equipped=id
	else:
		if not p.get("equipment_slots",{}) is Dictionary:return false
		var extra:Dictionary=p.get("equipment_slots",{}).duplicate()
		if id.is_empty():extra.erase(slot)
		else:extra[slot]=id
		p.equipment_slots=extra
	return true
static func modifiers(p:Dictionary,db:Dictionary)->Array:
	var pct=[0,0,0];var fixed=[0,0,0]
	for slot in SLOTS:
		var id=worn(p,slot)
		if id=="" or not db.has(id) or not owned(p,id):continue
		var r:Dictionary=db[id]
		if int(p.get("level",0))<int(r["usRequiredLevel"]) or not Addition.usable(p,id,r):continue
		var extra=Addition.bonus(p,id,r)
		for i in 3:
			pct[i]+=int(r.get("unAttrPercentAdd_"+str(i),0))+int(extra[i]);fixed[i]+=int(r.get("unAttrValueAdd_"+str(i),0))+int(extra[i+3])
	for pair in preload("res://game/paired_reserve.gd").pairs(p,db):
		var r:Dictionary=pair[1];var extra=Addition.bonus_for_piece(pair[0].get("mark",{}),r)
		for i in 3:
			pct[i]+=int(r.get("unAttrPercentAdd_"+str(i),0))+int(extra[i]);fixed[i]+=int(r.get("unAttrValueAdd_"+str(i),0))+int(extra[i+3])
	return [pct,fixed]
static func apply_stats(p:Dictionary,db:Dictionary,base:Array,mode:String="sum_round_once")->Array:
	var totals:Array=base.duplicate()
	if mode=="round_per_slot":
		for slot in SLOTS:
			var id=worn(p,slot)
			if not owned(p,id) or not db.has(id) or int(p.get("level",0))<int(db[id].usRequiredLevel) or not Addition.usable(p,id,db[id]):continue
			var extra=Addition.bonus(p,id,db[id])
			for i in 3:totals[i]+=roundi(int(base[i])*(int(db[id].get("unAttrPercentAdd_"+str(i),0))+int(extra[i]))*.01)+int(db[id].get("unAttrValueAdd_"+str(i),0))+int(extra[i+3])
		for pair in preload("res://game/paired_reserve.gd").pairs(p,db):
			var r:Dictionary=pair[1];var extra=Addition.bonus_for_piece(pair[0].get("mark",{}),r)
			for i in 3:totals[i]+=roundi(int(base[i])*(int(r.get("unAttrPercentAdd_"+str(i),0))+int(extra[i]))*.01)+int(r.get("unAttrValueAdd_"+str(i),0))+int(extra[i+3])
	else:
		var mod=modifiers(p,db)
		for i in 3:totals[i]+=roundi(int(base[i])*int(mod[0][i])*.01)+int(mod[1][i])
	return totals
static func socket_effects(p:Dictionary,db:Dictionary)->Dictionary:
	var out={"mana":0,"speed":0,"reduction":0,"experience":0,"power":0,"parts":[]}
	for slot in SLOTS:
		var id=worn(p,slot)
		if not owned(p,id) or not db.has(id) or int(p.get("level",0))<int(db[id].usRequiredLevel) or not Addition.usable(p,id,db[id]):continue
		var extra=Addition.gem_effects(Addition.record(p,id),db[id])
		for k in ["mana","speed","reduction","experience","power"]:out[k]+=int(extra.get(k,0))
		out.parts.append_array(extra.parts)
	for pair in preload("res://game/paired_reserve.gd").pairs(p,db):
		var extra=Addition.gem_effects(pair[0].get("mark",{}),pair[1])
		for k in ["mana","speed","reduction","experience","power"]:out[k]+=int(extra.get(k,0))
		out.parts.append_array(extra.parts)
	return out
## An original ring with a historical label/stat mismatch. Feed its native
## pair exactly once into the same base-speed pool as armor; never stack
## multiplicatively with boots or put these points into the mana columns.
static func speed_parts(p:Dictionary,db:Dictionary)->Array:
	var out=[0,0];var id=worn(p,"ring");var r=db.get(id,{})
	if owned(p,id) and r.get("paired_secondary","")=="spd" and int(p.get("level",0))>=int(r.get("usRequiredLevel",100000)) and Addition.usable(p,id,r):
		var v=_native_speed(r,Addition.record(p,id));out[0]+=v[0];out[1]+=v[1]
	for pair in preload("res://game/paired_reserve.gd").pairs(p,db):
		if pair[1].get("paired_secondary","")!="spd":continue
		var v=_native_speed(pair[1],pair[0].get("mark",{}));out[0]+=v[0];out[1]+=v[1]
	return out
static func _native_speed(r:Dictionary,mark:Dictionary)->Array:
	var rank=int(mark.get("rank",0));var bonus=r.get("addition_rows",{}).get(str(rank),[])
	return [int(r.unAttrPercentAdd_4)+(int(bonus[0]) if bonus.size()==2 else 0),int(r.unAttrValueAdd_7)+(int(bonus[1]) if bonus.size()==2 else 0)]
static func statline(row:Dictionary)->String:
	var a=[]
	if row.get("paired_secondary","")=="spd":a.append("敏捷 +%d%% / +%d（依5670数值列判断）"%[int(row.unAttrPercentAdd_4),int(row.unAttrValueAdd_7)])
	for i in 3:
		var pct=int(row.get("unAttrPercentAdd_"+str(i),0));var v=int(row.get("unAttrValueAdd_"+str(i),0))
		if pct!=0 or v!=0:a.append("%s +%d%% / +%d"%[["生命","法力","攻击"][i],pct,v])
	return "；".join(a)
static func compare(p:Dictionary,db:Dictionary,id:String)->String:
	if not db.has(id):return ""
	var slot=slot_for(id);var old=worn(p,slot)
	if old==id:return "当前已佩戴"
	if old=="":return "当前"+str(SLOTS.get(slot,""))+"槽为空"
	if not db.has(old):return "同槽旧物尚未验证"
	return "替换："+str(db[old].szName)+"（"+statline(db[old])+"）"
static func preview_delta(p:Dictionary,b,id:String)->String:
	var db:Dictionary=b.catalog.items
	if not db.has(id) or int(p.get("level",0))<int(db[id].usRequiredLevel):return ""
	var slot=slot_for(id)
	if worn(p,slot)==id:return ""
	var h:Dictionary=b.encounter.units[0]
	var base=[int(h.hp),maxi(1,roundi(float(h.mp)*float(b.values.mana_pool_scale))),int(h.atk)]
	var mode=str(b.values.accessory_stack);var current=apply_stats(p,db,base,mode)
	var hypothetical=p.duplicate(true)
	if not hypothetical.get("inventory") is Dictionary:return ""
	if not owned(hypothetical,id):hypothetical.inventory[id]=1
	if not change(hypothetical,slot,id):return ""
	var after=apply_stats(hypothetical,db,base,mode);var text=[]
	for i in 3:
		var delta=int(after[i])-int(current[i])
		if delta!=0:text.append(["生命","法力","攻击"][i]+("%+d"%delta))
	if slot=="ring" and (db[id].get("paired_secondary","")=="spd" or db.get(worn(p,slot),{}).get("paired_secondary","")=="spd"):
		var old=speed_parts(p,db);var new_speed=speed_parts(hypothetical,db)
		var delta=roundi(int(h.spd)*int(new_speed[0])*.01)+int(new_speed[1])-roundi(int(h.spd)*int(old[0])*.01)-int(old[1])
		if delta!=0:text.append("敏捷%+d（基础预览）"%delta)
	return "穿后："+("、".join(text) if not text.is_empty() else "属性不变")
