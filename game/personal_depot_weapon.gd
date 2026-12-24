extends RefCounted
## Custody only. No source here can grant/equip a weapon, add attack or issue a merchant receipt.
const School=preload("res://game/school_weapon.gd")
const Add=preload("res://game/addition_state.gd")
const SIG="e77c2510cd2c696d88d2c2dc1f87bd57125985d78a00bc3969a358f553642600"
static func candidate(id)->bool:
	return School.Src.weapon(id) and id.right(3) in ["000","010","020","030","040","050","060"]
static func issued(p:Dictionary,id:String)->bool:
	return candidate(id) and School.issued(p,id)
static func validate(src,codec)->Dictionary:
	var paths={}
	for rel in ["ini/shop.dat","ini/EquipmentName.ini","ini/WeaponSkillName.ini","ini/sdb_tsv/ItemType.tsv"]:
		var path=src.locate(rel)
		if path=="" or FileAccess.get_size(path)>(33554432 if rel.ends_with(".tsv") else 2097152):return {}
		paths[rel]=path
	var both=[]
	for rel in ["ini/EquipmentName.ini","ini/WeaponSkillName.ini"]:
		var b=FileAccess.get_file_as_bytes(paths[rel]);both.append(codec._decode(b,codec._utf8_probe(b)).replace("\r","").split("\n"))
	for cls in School.Src.CLASSES:
		var entry=cls+","+str(School.Src.CLASSES[cls][1])
		if both[0].count(entry)!=1 or both[1].count(entry)!=1:return {}
	var rawshop=FileAccess.get_file_as_bytes(paths["ini/shop.dat"]);var shop=codec._decode(rawshop,codec._utf8_probe(rawshop)).replace("\r","")
	if shop.count("\n[Shop1]\n")!=1:return {}
	var fields={}
	for line in shop.split("\n[Shop1]\n")[1].split("\n[")[0].split("\n",false):
		if line.count("=")!=1 or fields.has(line.get_slice("=",0)):return {}
		fields[line.get_slice("=",0)]=line.get_slice("=",1)
	if fields.get("ID")!="2" or fields.get("Type")!="1" or fields.get("Name")!="武器商" or fields.get("ItemAmount")!="56":return {}
	var goods={};var all_seen={}
	for i in 56:
		var id=fields.get("Item"+str(i),"")
		if all_seen.has(id) or not School.Src.Link.six(id):return {}
		all_seen[id]=true
		if candidate(id):goods[id]=true
	if goods.size()!=49:return {}
	var blob=FileAccess.get_file_as_bytes(paths["ini/sdb_tsv/ItemType.tsv"]);var data=blob.get_string_from_utf8()
	if blob.has(0) or not (data.to_utf8_buffer()==blob or blob[0]==239 and blob.slice(3)==data.to_utf8_buffer()):return {}
	var lines=data.split("\n",false);if lines.is_empty():return {}
	var col=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t")
	for key in ["uID","szName","uAmountLimit","ucRequiredProfession","strTypeDesc","ucGem1","ucGem2"]:
		if col.count(key)!=1:return {}
	var original={};var result={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r");var id=line.get_slice("\t",col.find("uID"))
		if not goods.has(id):continue
		var row=line.split("\t");var cls=School.Src.CLASSES[id.left(3)]
		if row.size()!=col.size() or original.has(id) or row[col.find("ucRequiredProfession")]!=str(cls[0]) or row[col.find("strTypeDesc")]!=cls[2] or row[col.find("ucGem1")]!="0" or row[col.find("ucGem2")]!="0":return {}
		var wear=Add.wear_cap({"uAmountLimit":row[col.find("uAmountLimit")]})
		if wear<=0 or row[col.find("szName")].is_empty():return {}
		original[id]=line;result[id]=[row[col.find("szName")],wear]
	if original.size()!=49:return {}
	var order=original.keys();order.sort();var serial=PackedStringArray()
	for k in order:serial.append(original[k])
	return result if "\n".join(serial).sha256_text()==SIG else {}
