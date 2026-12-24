extends RefCounted
## Custody only. No source here can grant/equip a weapon, add attack or issue a merchant receipt.
const School=preload("res://game/school_weapon.gd")
const Paid=preload("res://game/iron_custody_orders.gd")
const Sword=preload("res://game/sword_source.gd")
const Add=preload("res://game/addition_state.gd")
const SIG="1c165b8fb6a5c32b91b8b2897cbde93db4681ea13335a7058771dc3e78f29155"
static func candidate(id)->bool:
	return Sword.sword(id) or School.Src.weapon(id) and id.right(3) in ["000","010","020","030","040","050","060"]
static func issued(p:Dictionary,id:String,uid:=0)->bool:
	if Sword.sword(id):
		var proof=p.get(Paid.LICENSE,{})
		return not Paid.person(p).is_empty() and proof is Dictionary and Add.number(proof.get(id),1,1) and (id!=Paid.ID or Paid.verify(p,uid))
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
	var classes=School.Src.CLASSES.duplicate(true);classes["420"]=[1,"剑","剑"]
	for cls in classes:
		var entry=cls+","+str(classes[cls][1])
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
	if goods.size()!=56:return {}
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
		var row=line.split("\t");var cls=classes[id.left(3)]
		if row.size()!=col.size() or original.has(id) or row[col.find("ucRequiredProfession")]!=str(cls[0]) or row[col.find("strTypeDesc")]!=cls[2] or row[col.find("ucGem1")]!="0" or row[col.find("ucGem2")]!="0":return {}
		var wear=Add.wear_cap({"uAmountLimit":row[col.find("uAmountLimit")]})
		if wear<=0 or row[col.find("szName")].is_empty():return {}
		original[id]=line;result[id]=[row[col.find("szName")],wear]
	if original.size()!=56:return {}
	var order=original.keys();order.sort();var serial=PackedStringArray()
	for k in order:serial.append(original[k])
	return result if "\n".join(serial).sha256_text()==SIG else {}

const Native=preload("res://game/personal_depot_native_grade.gd")
static func custody_candidate(id)->bool:return Native.weapon(id)
static func custody_issued(p:Dictionary,id:String,uid:int)->bool:
	if not custody_candidate(id):return false
	var role=School.Role.get_role(p)
	var school=1 if id.begins_with("420") else int(School.Src.CLASSES.get(id.left(3),[0])[0])
	if role.is_empty() or int(role.school_id)!=school:return false
	var titles=load("res://game/premium_weapon_title.gd")
	if p.has(titles.KEY):
		var info=titles.state(p)
		if info.is_empty():return false
		# The source title survives bank custody; it is not an inventory
		# receipt and must be checked against the stored physical UID.
		var matches=[]
		for who in info.titles:
			var t=info.titles[who]
			if t.item==id or who==str(uid):matches.append([who,t.item])
		if not matches.is_empty():
			return matches.size()==1 and uid>0 and matches[0]==[str(uid),id]
	if id==Paid.ID:return Paid.verify(p,uid)
	var key=Paid.LICENSE if school==1 else School.RECEIPTS
	var license=p.get(key,{})
	return license is Dictionary and Add.number(license.get(id),1,1)
